-- 0002: favorit dan riwayat baca
create table public.user_favorites (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  source_id text not null,
  comic_slug text not null,
  comic_title text not null,
  cover_url text,
  category text not null default 'reading' check (category in ('reading', 'completed', 'plan')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (user_id, source_id, comic_slug)
);

create trigger user_favorites_updated_at before update on public.user_favorites
  for each row execute function private.set_updated_at();

-- satu baris per chapter; aplikasi melakukan upsert
create table public.reading_history (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  source_id text not null,
  comic_slug text not null,
  comic_title text not null,
  cover_url text,
  chapter_slug text not null,
  chapter_number numeric,
  chapter_title text,
  last_page integer not null default 0 check (last_page >= 0),
  total_pages integer not null default 0 check (total_pages >= 0),
  read_at timestamptz not null default now(),
  unique (user_id, source_id, comic_slug, chapter_slug)
);
create index reading_history_terbaru on public.reading_history (user_id, read_at desc);

alter table public.user_favorites enable row level security;
alter table public.reading_history enable row level security;
revoke all on public.user_favorites, public.reading_history from anon, authenticated;
grant select, insert, update, delete on public.user_favorites, public.reading_history
  to authenticated, service_role;

create policy favorit_milik_sendiri on public.user_favorites
  for all to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);
create policy riwayat_milik_sendiri on public.reading_history
  for all to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);
