-- 0005: ulasan, rilis, unduhan
create table public.app_reviews (
  id uuid primary key default gen_random_uuid(),
  user_id uuid references public.profiles(id) on delete set null,
  reviewer_name text not null check (length(btrim(reviewer_name)) between 1 and 40),
  rating integer not null check (rating between 1 and 5),
  comment text check (length(comment) <= 1000),
  created_at timestamptz not null default now()
);
create index app_reviews_terbaru on public.app_reviews (created_at desc);

create table public.app_releases (
  id uuid primary key default gen_random_uuid(),
  version text not null unique,
  changelog text,
  apk_arm64_url text,
  apk_arm32_url text,
  apk_universal_url text,
  arm64_size_mb numeric,
  arm32_size_mb numeric,
  universal_size_mb numeric,
  is_latest boolean not null default false,
  created_at timestamptz not null default now()
);
create unique index app_releases_satu_latest on public.app_releases (is_latest) where is_latest;

create table public.app_metrics (
  id smallint primary key default 1 check (id = 1),
  total_downloads bigint not null default 0
);
insert into public.app_metrics (id) values (1);

alter table public.app_reviews enable row level security;
alter table public.app_releases enable row level security;
alter table public.app_metrics enable row level security;
revoke all on public.app_reviews, public.app_releases, public.app_metrics from anon, authenticated;

-- user_id pada ulasan tidak dibuka ke publik
grant select (id, reviewer_name, rating, comment, created_at) on public.app_reviews to anon, authenticated;
grant select on public.app_releases, public.app_metrics to anon, authenticated;
grant select, insert, update, delete on public.app_reviews, public.app_releases, public.app_metrics to service_role;

create policy ulasan_baca on public.app_reviews for select to anon, authenticated using (true);
create policy rilis_baca on public.app_releases for select to anon, authenticated using (true);
create policy metrik_baca on public.app_metrics for select to anon, authenticated using (true);

create function public.increment_download_count() returns bigint
language sql security invoker set search_path = '' as $$
  update public.app_metrics set total_downloads = total_downloads + 1
  where id = 1 returning total_downloads;
$$;
revoke execute on function public.increment_download_count() from public, anon, authenticated;
grant execute on function public.increment_download_count() to service_role;

create view public.public_app_stats with (security_invoker = true) as
select
  m.total_downloads,
  (select round(avg(r.rating), 1) from public.app_reviews r) as average_rating,
  (select count(r.id) from public.app_reviews r) as review_count
from public.app_metrics m;
revoke all on public.public_app_stats from anon, authenticated;
grant select on public.public_app_stats to anon, authenticated, service_role;
