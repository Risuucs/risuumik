-- 0015: moderasi khusus akun Developer. Jalankan seluruh file sekali di SQL
-- Editor setelah 0014, sebelum web yang memakainya di-deploy.
--
-- Semua izin diperiksa di database. Tidak ada policy RLS yang memanggil fungsi
-- di schema private, jadi user biasa tidak terkena 42501 (lihat 0013).
-- Blokir tidak bisa menghentikan ulasan tamu (tanpa akun).
begin;

create table private.user_bans (
  user_id uuid primary key references public.profiles(id) on delete cascade,
  reason text check (reason is null or length(reason) <= 300),
  banned_until timestamptz, -- null = permanen
  banned_by uuid references public.profiles(id) on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table private.moderation_logs (
  id bigint generated always as identity primary key,
  actor_id uuid references public.profiles(id) on delete set null,
  target_user_id uuid references public.profiles(id) on delete set null,
  action text not null check (action in
    ('adjust_exp', 'delete_message', 'delete_comment', 'delete_review', 'ban_user', 'unban_user')),
  amount integer,
  ref_id text,
  reason text check (reason is null or length(reason) <= 300),
  created_at timestamptz not null default now()
);
create index moderation_logs_terbaru on private.moderation_logs (created_at desc);
create index moderation_logs_target on private.moderation_logs (target_user_id);

alter table private.user_bans enable row level security;
alter table private.moderation_logs enable row level security;
revoke all on private.user_bans, private.moderation_logs from public, anon, authenticated;

create function private.is_banned(p_user uuid) returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (select 1 from private.user_bans
                 where user_id = p_user and (banned_until is null or banned_until > now()));
$$;

create function private.require_developer() returns uuid
language plpgsql security definer set search_path = '' as $$
declare
  v_uid uuid := auth.uid();
begin
  if v_uid is null or not exists
     (select 1 from public.profiles where id = v_uid and is_developer) then
    raise exception 'bukan_developer' using errcode = '42501';
  end if;
  return v_uid;
end $$;

create function private.check_not_banned() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  if new.user_id = auth.uid() and private.is_banned(new.user_id) then
    raise exception 'akun_diblokir' using errcode = '42501';
  end if;
  return new;
end $$;

revoke execute on function private.is_banned(uuid), private.require_developer(), private.check_not_banned()
  from public, anon, authenticated;

create trigger global_messages_blokir before insert on public.global_messages
  for each row execute function private.check_not_banned();
create trigger chapter_comments_blokir before insert on public.chapter_comments
  for each row execute function private.check_not_banned();

-- Sama dengan 0010, ditambah penolakan akun diblokir. submit_web_review
-- memanggil fungsi ini, jadi ikut terlindungi. Grant lama tetap berlaku.
create or replace function public.submit_app_review(p_rating int, p_comment text default null)
returns void language plpgsql security definer set search_path = '' as $$
declare
  v_uid uuid := auth.uid();
  v_name text;
  v_comment text := nullif(btrim(coalesce(p_comment, ''), E' \t\r\n'), '');
begin
  if v_uid is null then
    raise exception 'harus_login' using errcode = '42501';
  end if;
  if private.is_banned(v_uid) then
    raise exception 'akun_diblokir' using errcode = '42501';
  end if;
  if p_rating is null or p_rating not between 1 and 5 then
    raise exception 'rating_tidak_sah';
  end if;
  if length(v_comment) > 300 then
    raise exception 'komentar_terlalu_panjang';
  end if;
  if not public.check_rate_limit('app_review', v_uid::text, 10, 3600) then
    raise exception 'ulasan_terlalu_sering';
  end if;
  select username into strict v_name from public.profiles where id = v_uid;
  insert into public.app_reviews (user_id, reviewer_name, rating, comment, source)
  values (v_uid, v_name, p_rating, v_comment, 'app')
  on conflict (user_id) where user_id is not null do update set
    reviewer_name = excluded.reviewer_name,
    rating = excluded.rating,
    comment = excluded.comment,
    source = 'app',
    updated_at = now();
end $$;

create function public.my_ban_status()
returns table (is_banned boolean, banned_until timestamptz, reason text)
language sql stable security definer set search_path = '' as $$
  select b.user_id is not null, b.banned_until, b.reason
  from (select 1) x
  left join private.user_bans b
    on b.user_id = auth.uid() and (b.banned_until is null or b.banned_until > now());
$$;

-- p_banned_only dipakai tab Diblokir agar tidak terpotong batas hasil cari.
create function public.admin_search_users(p_query text default '', p_limit int default 20, p_banned_only boolean default false)
returns table (
  id uuid, username text, tag_code text, avatar_url text, exp int, level int,
  is_developer boolean, created_at timestamptz,
  is_banned boolean, banned_until timestamptz, ban_reason text
)
language plpgsql stable security definer set search_path = '' as $$
declare
  -- % dan _ dari pengguna dicari apa adanya
  v_like text := '%' || replace(replace(replace(btrim(coalesce(p_query, '')),
                 '\', '\\'), '%', '\%'), '_', '\_') || '%';
begin
  perform private.require_developer();
  return query
    select p.id, p.username, p.tag_code, p.avatar_url, p.exp, p.level, p.is_developer, p.created_at,
           b.user_id is not null, b.banned_until, b.reason
    from public.profiles p
    left join private.user_bans b
      on b.user_id = p.id and (b.banned_until is null or b.banned_until > now())
    where (p.username ilike v_like or p.tag_code ilike v_like)
      and (not coalesce(p_banned_only, false) or b.user_id is not null)
    order by b.updated_at desc nulls last, lower(p.username), p.tag_code
    limit least(greatest(coalesce(p_limit, 20), 1), 50);
end $$;

create function public.admin_adjust_exp(p_target_id uuid, p_delta int, p_reason text default null)
returns jsonb
language plpgsql security definer set search_path = '' as $$
declare
  v_actor uuid := private.require_developer();
  v_exp int;
  v_level int;
begin
  if p_delta is null or p_delta = 0 or p_delta not between -100000 and 100000 then
    raise exception 'jumlah_exp_tidak_sah' using errcode = '22023';
  end if;
  perform 1 from public.profiles where id = p_target_id for no key update;
  if not found then
    raise exception 'user_tidak_ditemukan' using errcode = 'P0002';
  end if;
  update public.profiles p
  set exp = least(2000000000, greatest(0, p.exp::bigint + p_delta))
  where p.id = p_target_id
  returning p.exp, p.level into v_exp, v_level;
  insert into private.moderation_logs (actor_id, target_user_id, action, amount, reason)
  values (v_actor, p_target_id, 'adjust_exp', p_delta, nullif(btrim(p_reason), ''));
  return jsonb_build_object('id', p_target_id, 'exp', v_exp, 'level', v_level, 'delta', p_delta);
end $$;

create function public.admin_delete_message(p_message_id uuid, p_reason text default null)
returns void
language plpgsql security definer set search_path = '' as $$
declare
  v_actor uuid := private.require_developer();
  v_owner uuid;
begin
  delete from public.global_messages where id = p_message_id returning user_id into v_owner;
  if not found then
    raise exception 'sudah_dihapus' using errcode = 'P0002';
  end if;
  insert into private.moderation_logs (actor_id, target_user_id, action, ref_id, reason)
  values (v_actor, v_owner, 'delete_message', p_message_id::text, nullif(btrim(p_reason), ''));
end $$;

create function public.admin_delete_comment(p_comment_id uuid, p_reason text default null)
returns void
language plpgsql security definer set search_path = '' as $$
declare
  v_actor uuid := private.require_developer();
  v_owner uuid;
begin
  delete from public.chapter_comments where id = p_comment_id returning user_id into v_owner;
  if not found then
    raise exception 'sudah_dihapus' using errcode = 'P0002';
  end if;
  insert into private.moderation_logs (actor_id, target_user_id, action, ref_id, reason)
  values (v_actor, v_owner, 'delete_comment', p_comment_id::text, nullif(btrim(p_reason), ''));
end $$;

-- Catatan hadiah di private.exp_bonus sengaja dibiarkan: +1.000 EXP tidak bisa dipanen ulang.
create function public.admin_delete_review(p_review_id uuid, p_reason text default null)
returns void
language plpgsql security definer set search_path = '' as $$
declare
  v_actor uuid := private.require_developer();
  v_owner uuid;
begin
  delete from public.app_reviews where id = p_review_id returning user_id into v_owner;
  if not found then
    raise exception 'sudah_dihapus' using errcode = 'P0002';
  end if;
  insert into private.moderation_logs (actor_id, target_user_id, action, ref_id, reason)
  values (v_actor, v_owner, 'delete_review', p_review_id::text, nullif(btrim(p_reason), ''));
end $$;

create function public.admin_ban_user(p_target_id uuid, p_hours int default null, p_reason text default null)
returns void
language plpgsql security definer set search_path = '' as $$
declare
  v_actor uuid := private.require_developer();
  v_developer boolean;
  v_reason text := nullif(btrim(p_reason), '');
begin
  select p.is_developer into v_developer from public.profiles p where p.id = p_target_id;
  if not found then
    raise exception 'user_tidak_ditemukan' using errcode = 'P0002';
  end if;
  if p_target_id = v_actor or v_developer then
    raise exception 'tidak_bisa_blokir_developer' using errcode = '42501';
  end if;
  if p_hours is not null and p_hours not between 1 and 8760 then
    raise exception 'durasi_tidak_sah' using errcode = '22023';
  end if;
  insert into private.user_bans (user_id, reason, banned_until, banned_by)
  values (p_target_id, v_reason, now() + make_interval(hours => p_hours), v_actor)
  on conflict (user_id) do update set
    reason = excluded.reason, banned_until = excluded.banned_until,
    banned_by = excluded.banned_by, updated_at = now();
  insert into private.moderation_logs (actor_id, target_user_id, action, amount, reason)
  values (v_actor, p_target_id, 'ban_user', p_hours, v_reason);
end $$;

create function public.admin_unban_user(p_target_id uuid, p_reason text default null)
returns void
language plpgsql security definer set search_path = '' as $$
declare
  v_actor uuid := private.require_developer();
begin
  delete from private.user_bans where user_id = p_target_id;
  if not found then
    raise exception 'tidak_diblokir' using errcode = 'P0002';
  end if;
  insert into private.moderation_logs (actor_id, target_user_id, action, reason)
  values (v_actor, p_target_id, 'unban_user', nullif(btrim(p_reason), ''));
end $$;

create function public.admin_list_logs(p_limit int default 50)
returns table (
  id bigint, action text, amount int, ref_id text, reason text, created_at timestamptz,
  actor_name text, target_name text
)
language plpgsql stable security definer set search_path = '' as $$
begin
  perform private.require_developer();
  return query
    select l.id, l.action, l.amount, l.ref_id, l.reason, l.created_at, a.username, t.username
    from private.moderation_logs l
    left join public.profiles a on a.id = l.actor_id
    left join public.profiles t on t.id = l.target_user_id
    order by l.created_at desc, l.id desc
    limit least(greatest(coalesce(p_limit, 50), 1), 100);
end $$;

revoke execute on function public.my_ban_status() from public, anon, authenticated;
grant execute on function public.my_ban_status() to authenticated;
revoke execute on function public.admin_search_users(text, int, boolean) from public, anon, authenticated;
grant execute on function public.admin_search_users(text, int, boolean) to authenticated;
revoke execute on function public.admin_adjust_exp(uuid, int, text) from public, anon, authenticated;
grant execute on function public.admin_adjust_exp(uuid, int, text) to authenticated;
revoke execute on function public.admin_delete_message(uuid, text) from public, anon, authenticated;
grant execute on function public.admin_delete_message(uuid, text) to authenticated;
revoke execute on function public.admin_delete_comment(uuid, text) from public, anon, authenticated;
grant execute on function public.admin_delete_comment(uuid, text) to authenticated;
revoke execute on function public.admin_delete_review(uuid, text) from public, anon, authenticated;
grant execute on function public.admin_delete_review(uuid, text) to authenticated;
revoke execute on function public.admin_ban_user(uuid, int, text) from public, anon, authenticated;
grant execute on function public.admin_ban_user(uuid, int, text) to authenticated;
revoke execute on function public.admin_unban_user(uuid, text) from public, anon, authenticated;
grant execute on function public.admin_unban_user(uuid, text) to authenticated;
revoke execute on function public.admin_list_logs(int) from public, anon, authenticated;
grant execute on function public.admin_list_logs(int) to authenticated;

commit;
