-- 0017: ikuti, teman, profil publik, dan cari member.
-- Jalankan seluruh file sekali di SQL Editor setelah 0016.
begin;

-- Relasi searah. Teman = dua baris yang saling berbalas.
create table public.user_follows (
  follower_id uuid not null references public.profiles(id) on delete cascade,
  following_id uuid not null references public.profiles(id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (follower_id, following_id),
  check (follower_id <> following_id)
);
create index user_follows_diikuti on public.user_follows (following_id, follower_id);

alter table public.user_follows enable row level security;
revoke all on public.user_follows from anon, authenticated;
grant select on public.user_follows to anon, authenticated;
grant insert (follower_id, following_id), delete on public.user_follows to authenticated;
grant select, insert, update, delete on public.user_follows to service_role;

create policy user_follows_baca on public.user_follows
  for select to anon, authenticated using (true);
create policy user_follows_ikuti on public.user_follows
  for insert to authenticated with check ((select auth.uid()) = follower_id);
create policy user_follows_batal on public.user_follows
  for delete to authenticated using ((select auth.uid()) = follower_id);

-- Maksimal 60 kali mengikuti per jam. Security definer seperti
-- private.limit_send(): klien tidak butuh akses ke schema private.
create function private.limit_follow() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  if new.follower_id = auth.uid()
     and not public.check_rate_limit('follow', new.follower_id::text, 60, 3600) then
    raise exception 'ikuti_terlalu_sering';
  end if;
  return new;
end $$;
revoke execute on function private.limit_follow() from public, anon, authenticated;
create trigger user_follows_batas before insert on public.user_follows
  for each row execute function private.limit_follow();

-- Hanya tiga angka; judul, favorit, dan waktu baca tidak ikut keluar.
create function public.get_public_reading_stats(p_user_id uuid)
returns table (chapters integer, comics integer, minutes integer)
language sql stable security definer set search_path = '' as $$
  select
    (select count(*)::int from private.exp_events e where e.user_id = p_user_id),
    (select count(*)::int from (
       select h.source_id, h.comic_slug from public.reading_history h where h.user_id = p_user_id
       union
       select e.source_id, e.comic_slug from private.exp_events e where e.user_id = p_user_id
     ) k),
    coalesce((select m.minutes from private.reading_minutes m where m.user_id = p_user_id), 0)
$$;

-- Fungsi di bawah hanya membaca data yang memang publik, jadi berjalan dengan
-- hak pemanggil (RLS tetap berlaku).
create function public.get_profile_by_tag(p_number int)
returns table (
  id uuid, username text, handle text, tag_code text, avatar_url text, exp int, level int,
  is_developer boolean, created_at timestamptz,
  followers int, following int, friends int, i_follow boolean, follows_me boolean
)
language sql stable set search_path = '' as $$
  select p.id, p.username, p.handle, p.tag_code, p.avatar_url, p.exp, p.level,
    p.is_developer, p.created_at,
    (select count(*)::int from public.user_follows f where f.following_id = p.id),
    (select count(*)::int from public.user_follows f where f.follower_id = p.id),
    (select count(*)::int from public.user_follows f
       join public.user_follows b on b.follower_id = f.following_id and b.following_id = f.follower_id
     where f.follower_id = p.id),
    exists (select 1 from public.user_follows f where f.follower_id = auth.uid() and f.following_id = p.id),
    exists (select 1 from public.user_follows f where f.follower_id = p.id and f.following_id = auth.uid())
  from public.profiles p
  where p.tag_code = '#' || p_number;
$$;

create function public.search_members(p_query text, p_limit int default 20)
returns table (
  id uuid, username text, handle text, tag_code text, avatar_url text, level int,
  is_developer boolean, i_follow boolean, follows_me boolean
)
language sql stable set search_path = '' as $$
  with q as (
    select raw, ltrim(raw, '@#') as term,
      -- %, _, dan \ dicari apa adanya
      replace(replace(replace(ltrim(raw, '@#'), '\', '\\'), '%', '\%'), '_', '\_') as esc
    from (select left(btrim(coalesce(p_query, '')), 50) as raw) x
  )
  select p.id, p.username, p.handle, p.tag_code, p.avatar_url, p.level, p.is_developer,
    exists (select 1 from public.user_follows f where f.follower_id = auth.uid() and f.following_id = p.id),
    exists (select 1 from public.user_follows f where f.follower_id = p.id and f.following_id = auth.uid())
  from q, public.profiles p
  where q.term <> '' and case
    -- diawali #: hanya nomor
    when q.raw like '#%' then p.tag_code like '#' || q.esc || '%'
    else p.username ilike '%' || q.esc || '%'
      or p.handle ilike '%' || q.esc || '%'
      or (q.term ~ '^[0-9]+$' and p.tag_code like '#' || q.esc || '%')
  end
  order by p.tag_code = '#' || q.term desc, lower(p.handle) = lower(q.term) desc,
    length(p.tag_code), p.tag_code
  limit least(greatest(coalesce(p_limit, 20), 1), 50);
$$;

-- p_kind: followers | following | friends. Yang terbaru di atas.
create function public.list_connections(p_user_id uuid, p_kind text, p_limit int default 50, p_offset int default 0)
returns table (
  id uuid, username text, handle text, tag_code text, avatar_url text, level int,
  is_developer boolean, i_follow boolean, follows_me boolean
)
language sql stable set search_path = '' as $$
  with rel as (
    select f.follower_id as other, f.created_at from public.user_follows f
    where p_kind = 'followers' and f.following_id = p_user_id
    union all
    select f.following_id, f.created_at from public.user_follows f
    where p_kind = 'following' and f.follower_id = p_user_id
    union all
    select f.following_id, greatest(f.created_at, b.created_at) from public.user_follows f
    join public.user_follows b on b.follower_id = f.following_id and b.following_id = f.follower_id
    where p_kind = 'friends' and f.follower_id = p_user_id
  )
  select p.id, p.username, p.handle, p.tag_code, p.avatar_url, p.level, p.is_developer,
    exists (select 1 from public.user_follows f where f.follower_id = auth.uid() and f.following_id = p.id),
    exists (select 1 from public.user_follows f where f.follower_id = p.id and f.following_id = auth.uid())
  from rel join public.profiles p on p.id = rel.other
  order by rel.created_at desc, p.id
  limit least(greatest(coalesce(p_limit, 50), 1), 50)
  offset greatest(coalesce(p_offset, 0), 0);
$$;

do $$
declare f text;
begin
  foreach f in array array[
    'public.get_public_reading_stats(uuid)',
    'public.get_profile_by_tag(int)',
    'public.search_members(text, int)',
    'public.list_connections(uuid, text, int, int)'
  ] loop
    execute format('revoke execute on function %s from public, anon, authenticated', f);
    execute format('grant execute on function %s to anon, authenticated', f);
  end loop;
end $$;

commit;
