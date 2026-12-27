-- 0011: statistik baca di Profil (bab, komik, menit)
begin;

create table private.reading_minutes (
  user_id uuid primary key references public.profiles(id) on delete cascade,
  minutes integer not null default 0 check (minutes >= 0),
  last_at timestamptz not null default now()
);
alter table private.reading_minutes enable row level security;
revoke all on private.reading_minutes from public, anon, authenticated;

-- Dipanggil aplikasi tiap menit membaca. Server menolak yang terlalu rapat.
create function public.add_reading_minute()
returns void
language plpgsql security definer set search_path = '' as $$
declare
  v_uid uuid := (select auth.uid());
begin
  if v_uid is null then
    raise exception 'harus login' using errcode = '42501';
  end if;
  insert into private.reading_minutes as m (user_id, minutes) values (v_uid, 1)
  on conflict (user_id) do update
    set minutes = m.minutes + 1, last_at = now()
    where m.last_at <= now() - interval '55 seconds';
end $$;

-- Bab = chapter tamat yang tercatat untuk EXP. Komik = judul berbeda.
create function public.my_reading_stats()
returns table (chapters integer, comics integer, minutes integer)
language sql stable security definer set search_path = '' as $$
  select
    (select count(*)::int from private.exp_events e where e.user_id = (select auth.uid())),
    (select count(*)::int from (
       select h.source_id, h.comic_slug from public.reading_history h
       where h.user_id = (select auth.uid())
       union
       select e.source_id, e.comic_slug from private.exp_events e
       where e.user_id = (select auth.uid())
     ) k),
    coalesce((select m.minutes from private.reading_minutes m
              where m.user_id = (select auth.uid())), 0)
$$;

revoke execute on function public.add_reading_minute(), public.my_reading_stats()
  from public, anon;
grant execute on function public.add_reading_minute(), public.my_reading_stats()
  to authenticated;

commit;
