-- 0006: jadwal rilis (day_of_week: 0 = Minggu)
create table public.comic_schedule_entries (
  id uuid primary key default gen_random_uuid(),
  source_id text not null,
  comic_slug text not null,
  title text not null,
  cover_url text,
  day_of_week integer not null check (day_of_week between 0 and 6),
  release_time time,
  latest_chapter text,
  status text not null default 'ongoing' check (status in ('ongoing', 'hiatus', 'delayed')),
  updated_at timestamptz not null default now(),
  unique (source_id, comic_slug, day_of_week)
);
create index jadwal_hari on public.comic_schedule_entries (day_of_week, release_time);
create trigger jadwal_updated_at before update on public.comic_schedule_entries
  for each row execute function private.set_updated_at();

alter table public.comic_schedule_entries enable row level security;
revoke all on public.comic_schedule_entries from anon, authenticated;
grant select on public.comic_schedule_entries to anon, authenticated;
grant select, insert, update, delete on public.comic_schedule_entries to service_role;
create policy jadwal_baca on public.comic_schedule_entries
  for select to anon, authenticated using (true);
