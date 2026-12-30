-- 0018: Upgrade Komunitas v2 (reply/quote, slow mode 10s, pengumuman, reaksi emoji, leaderboard EXP).
-- Jalankan seluruh file sekali di SQL Editor setelah 0017.
begin;

-- ---------------------------------------------------------------------------
-- 1. Alter public.global_messages (+ reply_to_id, is_pinned)
-- ---------------------------------------------------------------------------
alter table public.global_messages
  add column if not exists reply_to_id uuid references public.global_messages(id) on delete set null,
  add column if not exists is_pinned boolean not null default false;

create index if not exists global_messages_reply_to
  on public.global_messages (reply_to_id) where reply_to_id is not null;

create index if not exists global_messages_user_created
  on public.global_messages (user_id, created_at desc);

-- Izinkan klien authenticated menyertakan reply_to_id saat mengirim pesan.
-- is_pinned sengaja tidak di-grant agar hanya developer/service_role yang bisa pin.
grant insert (reply_to_id) on public.global_messages to authenticated;

-- ---------------------------------------------------------------------------
-- 2. Trigger slow mode server-side (10 detik) untuk non-developer
-- ---------------------------------------------------------------------------
create function private.check_chat_slow_mode() returns trigger
language plpgsql security definer set search_path = '' as $$
declare
  v_is_dev boolean;
  v_last_created_at timestamptz;
begin
  if new.user_id is null or new.user_id is distinct from auth.uid() then
    return new;
  end if;

  select p.is_developer into v_is_dev
  from public.profiles p
  where p.id = new.user_id;

  if coalesce(v_is_dev, false) then
    return new;
  end if;

  select max(m.created_at) into v_last_created_at
  from public.global_messages m
  where m.user_id = new.user_id;

  if v_last_created_at is not null and now() - v_last_created_at < interval '10 seconds' then
    raise exception 'slow_mode_active' using errcode = 'P0001';
  end if;

  return new;
end $$;

revoke execute on function private.check_chat_slow_mode() from public, anon, authenticated;

drop trigger if exists global_messages_slow_mode on public.global_messages;
create trigger global_messages_slow_mode before insert on public.global_messages
  for each row execute function private.check_chat_slow_mode();

-- ---------------------------------------------------------------------------
-- 3. Tabel public.community_announcements
-- ---------------------------------------------------------------------------
create table public.community_announcements (
  id uuid primary key default gen_random_uuid(),
  author_id uuid not null references public.profiles(id) on delete cascade,
  title text not null check (length(btrim(title)) between 1 and 120),
  content text not null check (length(btrim(content)) between 1 and 4000),
  image_url text check (image_url is null or image_url ~ '^https://'),
  is_pinned boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index community_announcements_feed
  on public.community_announcements (is_pinned desc, created_at desc);

create index community_announcements_author
  on public.community_announcements (author_id);

alter table public.community_announcements enable row level security;
revoke all on public.community_announcements from public, anon, authenticated;
grant select on public.community_announcements to anon, authenticated;
grant insert (author_id, title, content, image_url, is_pinned) on public.community_announcements to authenticated;
grant update (title, content, image_url, is_pinned, updated_at) on public.community_announcements to authenticated;
grant delete on public.community_announcements to authenticated;
grant select, insert, update, delete on public.community_announcements to service_role;

create policy community_announcements_select on public.community_announcements
  for select to anon, authenticated using (true);

create policy community_announcements_insert on public.community_announcements
  for insert to authenticated
  with check (
    (select auth.uid()) = author_id
    and (select exists (
      select 1 from public.profiles p
      where p.id = (select auth.uid()) and p.is_developer
    ))
  );

create policy community_announcements_update on public.community_announcements
  for update to authenticated
  using (
    (select exists (
      select 1 from public.profiles p
      where p.id = (select auth.uid()) and p.is_developer
    ))
  )
  with check (
    (select exists (
      select 1 from public.profiles p
      where p.id = (select auth.uid()) and p.is_developer
    ))
  );

create policy community_announcements_delete on public.community_announcements
  for delete to authenticated
  using (
    (select exists (
      select 1 from public.profiles p
      where p.id = (select auth.uid()) and p.is_developer
    ))
  );

-- ---------------------------------------------------------------------------
-- 4. Tabel public.announcement_reactions & RPC toggle_announcement_reaction
-- ---------------------------------------------------------------------------
create table public.announcement_reactions (
  announcement_id uuid not null references public.community_announcements(id) on delete cascade,
  user_id uuid not null references public.profiles(id) on delete cascade,
  emoji text not null check (emoji in ('👍', '❤️', '🔥', '😂', '😮', '🎉')),
  created_at timestamptz not null default now(),
  primary key (announcement_id, user_id, emoji)
);

create index announcement_reactions_ann
  on public.announcement_reactions (announcement_id);

alter table public.announcement_reactions enable row level security;
revoke all on public.announcement_reactions from public, anon, authenticated;
grant select on public.announcement_reactions to anon, authenticated;
grant select, insert, update, delete on public.announcement_reactions to service_role;

create policy announcement_reactions_select on public.announcement_reactions
  for select to anon, authenticated using (true);

create function public.toggle_announcement_reaction(
  p_announcement_id uuid,
  p_emoji text
) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare
  v_uid uuid := auth.uid();
  v_active boolean;
  v_count int;
begin
  if v_uid is null then
    raise exception 'harus_login' using errcode = '42501';
  end if;

  if private.is_banned(v_uid) then
    raise exception 'akun_diblokir' using errcode = '42501';
  end if;

  if p_emoji is null or p_emoji not in ('👍', '❤️', '🔥', '😂', '😮', '🎉') then
    raise exception 'emoji_tidak_sah' using errcode = '22023';
  end if;

  if not exists (
    select 1 from public.community_announcements a
    where a.id = p_announcement_id
  ) then
    raise exception 'pengumuman_tidak_ditemukan' using errcode = 'P0002';
  end if;

  delete from public.announcement_reactions r
  where r.announcement_id = p_announcement_id
    and r.user_id = v_uid
    and r.emoji = p_emoji;

  if found then
    v_active := false;
  else
    insert into public.announcement_reactions (announcement_id, user_id, emoji)
    values (p_announcement_id, v_uid, p_emoji);
    v_active := true;
  end if;

  select count(*)::int into v_count
  from public.announcement_reactions r
  where r.announcement_id = p_announcement_id
    and r.emoji = p_emoji;

  return jsonb_build_object('active', v_active, 'count', v_count);
end $$;

revoke execute on function public.toggle_announcement_reaction(uuid, text) from public, anon, authenticated;
grant execute on function public.toggle_announcement_reaction(uuid, text) to authenticated;

-- ---------------------------------------------------------------------------
-- 5. Index & RPC Leaderboard Top EXP
-- ---------------------------------------------------------------------------
create index if not exists profiles_exp_leaderboard
  on public.profiles (exp desc, created_at asc, id asc);

create function public.get_exp_leaderboard(
  p_limit int default 15,
  p_offset int default 0,
  p_include_dev boolean default false
)
returns table (
  rank bigint,
  user_id uuid,
  username text,
  handle text,
  tag_code text,
  avatar_url text,
  level int,
  exp int,
  is_developer boolean
)
language sql stable security definer set search_path = '' as $$
  with ranked as (
    select
      row_number() over (order by p.exp desc, p.created_at asc, p.id asc) as rank,
      p.id as user_id,
      p.username,
      p.handle,
      p.tag_code,
      p.avatar_url,
      p.level,
      p.exp,
      p.is_developer
    from public.profiles p
    where coalesce(p_include_dev, false) or not p.is_developer
  )
  select r.rank, r.user_id, r.username, r.handle, r.tag_code, r.avatar_url, r.level, r.exp, r.is_developer
  from ranked r
  order by r.rank
  limit least(greatest(coalesce(p_limit, 15), 1), 50)
  offset greatest(coalesce(p_offset, 0), 0);
$$;

create function public.get_my_leaderboard_rank(
  p_include_dev boolean default false
)
returns table (
  rank bigint,
  user_id uuid,
  username text,
  handle text,
  tag_code text,
  avatar_url text,
  level int,
  exp int,
  is_developer boolean
)
language sql stable security definer set search_path = '' as $$
  with ranked as (
    select
      row_number() over (order by p.exp desc, p.created_at asc, p.id asc) as rank,
      p.id as user_id,
      p.username,
      p.handle,
      p.tag_code,
      p.avatar_url,
      p.level,
      p.exp,
      p.is_developer
    from public.profiles p
    where coalesce(p_include_dev, false) or not p.is_developer
  )
  select r.rank, r.user_id, r.username, r.handle, r.tag_code, r.avatar_url, r.level, r.exp, r.is_developer
  from ranked r
  where auth.uid() is not null
    and r.user_id = auth.uid();
$$;

revoke execute on function public.get_exp_leaderboard(int, int, boolean) from public, anon, authenticated;
grant execute on function public.get_exp_leaderboard(int, int, boolean) to anon, authenticated;

revoke execute on function public.get_my_leaderboard_rank(boolean) from public, anon, authenticated;
grant execute on function public.get_my_leaderboard_rank(boolean) to authenticated;

commit;
