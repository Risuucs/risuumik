-- 0001: profil user
create schema if not exists private;
revoke all on schema private from public, anon, authenticated;

create table public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  username text not null check (length(btrim(username)) between 1 and 30),
  tag_code text not null unique,
  avatar_url text check (avatar_url is null or (avatar_url ~ '^https://' and length(avatar_url) <= 500)),
  exp integer not null default 0 check (exp >= 0),
  level integer not null default 1 check (level >= 1),
  likes_count integer not null default 0 check (likes_count >= 0),
  streak_days integer not null default 1 check (streak_days >= 0),
  pet_name text not null default 'Risuu' check (length(btrim(pet_name)) between 1 and 20),
  pet_level integer not null default 1 check (pet_level >= 1),
  pet_exp integer not null default 0 check (pet_exp >= 0),
  pet_mood text not null default 'happy' check (pet_mood in ('happy', 'normal', 'sleepy')),
  updated_at timestamptz not null default now(),
  created_at timestamptz not null default now()
);

create function private.set_updated_at() returns trigger
language plpgsql set search_path = '' as $$
begin
  new.updated_at := now();
  return new;
end $$;

create trigger profiles_updated_at before update on public.profiles
  for each row execute function private.set_updated_at();

create function private.handle_new_user() returns trigger
language plpgsql security definer set search_path = '' as $$
declare
  v_tag text;
begin
  loop
    v_tag := '#' || (1000000 + floor(random() * 9000000))::int;
    exit when not exists (select 1 from public.profiles where tag_code = v_tag);
  end loop;
  insert into public.profiles (id, username, tag_code)
  values (
    new.id,
    coalesce(nullif(btrim(left(new.raw_user_meta_data ->> 'username', 30)), ''), 'Pembaca'),
    v_tag
  );
  return new;
end $$;

create trigger on_auth_user_created after insert on auth.users
  for each row execute function private.handle_new_user();

-- user yang sudah terdaftar sebelum migrasi ini
insert into public.profiles (id, username, tag_code)
select u.id, 'Pembaca', '#' || (1000000 + row_number() over (order by u.created_at, u.id))
from auth.users u
on conflict (id) do nothing;

alter table public.profiles enable row level security;
revoke all on public.profiles from anon, authenticated;
grant select on public.profiles to anon, authenticated;
grant update (username, avatar_url, pet_name) on public.profiles to authenticated;
grant select, insert, update, delete on public.profiles to service_role;

create policy profiles_baca on public.profiles
  for select to anon, authenticated using (true);
create policy profiles_ubah_sendiri on public.profiles
  for update to authenticated
  using ((select auth.uid()) = id)
  with check ((select auth.uid()) = id);
