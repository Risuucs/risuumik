-- Jalankan di database uji, bukan produksi. Semua di-rollback.
begin;
insert into auth.users (id, email) values ('00000000-0000-0000-0000-0000000000b1', 'stat@uji.local');
select set_config('request.jwt.claims', '{"sub":"00000000-0000-0000-0000-0000000000b1"}', true);
set local role authenticated;

insert into public.reading_history (user_id, source_id, comic_slug, comic_title, chapter_slug)
values ('00000000-0000-0000-0000-0000000000b1', 's', 'a', 'A', '1'),
       ('00000000-0000-0000-0000-0000000000b1', 's', 'a', 'A', '2'),
       ('00000000-0000-0000-0000-0000000000b1', 's', 'b', 'B', '1');
select public.award_chapter_exp('s', 'a', '1');
select public.add_reading_minute();
select public.add_reading_minute(); -- terlalu rapat, tidak dihitung

do $$
declare r record;
begin
  select * into r from public.my_reading_stats();
  if (r.chapters, r.comics, r.minutes) is distinct from (1, 2, 1) then
    raise exception 'statistik salah: %', r;
  end if;
end $$;

reset role;
set local role anon;
do $$
begin
  perform public.add_reading_minute();
  raise exception 'anon tidak boleh';
exception when insufficient_privilege then null;
end $$;

rollback;
\echo UJI STATISTIK LULUS
