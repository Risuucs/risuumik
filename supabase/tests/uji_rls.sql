-- Jalankan seluruh file di SQL Editor setelah semua migrasi (sampai 0013).
-- Lulus = selesai tanpa error. Semua data uji dibatalkan oleh ROLLBACK.
begin;
do $$
declare
  a uuid := gen_random_uuid();
  b uuid := gen_random_uuid();
  n int;
  r jsonb;
  q text;
begin
  insert into auth.users (id, email) values (a, a || '@uji.local'), (b, b || '@uji.local');
  assert (select count(*) from public.profiles where id in (a, b)) = 2, 'trigger profil gagal';

  -- sebagai user A
  -- Paksa trigger level dikompilasi ulang. Tanpa ini, plpgsql memakai cache dari
  -- pendaftaran di atas (dijalankan pemilik) sehingga galat izin tidak muncul,
  -- padahal setiap permintaan asli memulai transaksi baru.
  alter function private.set_level() set search_path = '';
  perform set_config('request.jwt.claims', json_build_object('sub', a, 'role', 'authenticated')::text, true);
  set local role authenticated;

  update public.profiles set username = 'A' where id = a;
  get diagnostics n = row_count; assert n = 1, 'A tidak bisa ubah nama sendiri';
  update public.profiles set pet_name = 'Momo' where id = a;
  get diagnostics n = row_count; assert n = 1, 'A tidak bisa ubah nama pet sendiri';
  update public.profiles set avatar_url = 'https://contoh.test/a.jpg' where id = a;
  get diagnostics n = row_count; assert n = 1, 'A tidak bisa ubah avatar sendiri';
  assert exists (select 1 from public.profiles where id = a and username = 'A'
                 and pet_name = 'Momo' and avatar_url = 'https://contoh.test/a.jpg'),
    'perubahan profil A tidak tersimpan';

  -- profil orang lain: tidak satu baris pun berubah
  foreach q in array array[
    format('update public.profiles set username = ''X'' where id = %L', b),
    format('update public.profiles set pet_name = ''X'' where id = %L', b),
    format('update public.profiles set avatar_url = ''https://contoh.test/x.jpg'' where id = %L', b)
  ] loop
    execute q;
    get diagnostics n = row_count; assert n = 0, 'A bisa ubah profil B: ' || q;
  end loop;

  foreach q in array array[
    format('update public.profiles set exp = 9999 where id = %L', a),
    format('update public.profiles set level = 1000 where id = %L', a),
    format('update public.profiles set is_developer = true where id = %L', a),
    format('insert into public.user_favorites (user_id, source_id, comic_slug, comic_title) values (%L, ''s'', ''k'', ''J'')', b),
    format('insert into public.global_messages (user_id, content) values (%L, ''palsu'')', b),
    format('insert into storage.objects (bucket_id, name) values (''avatars'', %L)', b || '/x.png'),
    'select * from private.exp_events',
    'select public.increment_download_count()',
    'insert into public.app_reviews (reviewer_name, rating) values (''x'', 5)'
  ] loop
    begin
      execute q;
      raise exception 'BOCOR (authenticated): %', q;
    exception when insufficient_privilege then null;
    end;
  end loop;

  insert into storage.objects (bucket_id, name) values ('avatars', a || '/x.png');
  insert into public.user_favorites (user_id, source_id, comic_slug, comic_title) values (a, 's', 'k', 'J');

  r := public.award_chapter_exp('s', 'k', 'c1');
  assert (r ->> 'awarded')::boolean and (r ->> 'exp')::int = 20, 'EXP pertama gagal';
  assert public.award_chapter_exp('s', 'k', 'c1') ->> 'reason' = 'duplicate', 'dedup gagal';
  assert public.award_chapter_exp('s', 'k', 'c2') ->> 'reason' = 'cooldown', 'jeda gagal';

  reset role;
  insert into private.exp_events (user_id, source_id, comic_slug, chapter_slug)
  select a, 's', 'k', 'isi' || g from generate_series(1, 49) g;
  set local role authenticated;
  assert public.award_chapter_exp('s', 'k', 'c3') ->> 'reason' = 'daily_limit', 'batas harian gagal';

  -- user B tidak melihat favorit A
  perform set_config('request.jwt.claims', json_build_object('sub', b, 'role', 'authenticated')::text, true);
  select count(*) into n from public.user_favorites where user_id = a;
  assert n = 0, 'B bisa melihat favorit A';

  -- sebagai tamu
  reset role;
  perform set_config('request.jwt.claims', '{"role":"anon"}', true);
  set local role anon;
  perform * from public.public_app_stats;
  foreach q in array array[
    'select * from public.global_messages',
    'select * from public.user_favorites',
    'select user_id from public.app_reviews',
    'select public.increment_download_count()',
    'select public.award_chapter_exp(''s'', ''k'', ''c'')',
    'insert into public.app_reviews (reviewer_name, rating) values (''x'', 5)'
  ] loop
    begin
      execute q;
      raise exception 'BOCOR (anon): %', q;
    exception when insufficient_privilege then null;
    end;
  end loop;

  -- sebagai server
  reset role;
  set local role service_role;
  perform public.increment_download_count();
  insert into public.app_reviews (reviewer_name, rating) values ('Tamu', 5);
  reset role;
  raise notice 'SEMUA UJI LULUS';
end $$;
rollback;
