-- Jalankan di database uji setelah 0012. Lulus = selesai tanpa error.
-- Semua data uji dibatalkan oleh ROLLBACK.
begin;
do $$
declare
  a uuid := gen_random_uuid();
  d uuid := gen_random_uuid();
  n int;
  r jsonb;
  q text;
  komen text;
  t record;
  hari timestamptz := date_trunc('day', now() at time zone 'Asia/Jakarta') at time zone 'Asia/Jakarta';
begin
  insert into auth.users (id, email) values (a, a || '@uji.local'), (d, d || '@uji.local');
  update public.profiles set is_developer = true where id = d;
  komen := format('insert into public.chapter_comments (user_id, comic_key, content) values (%L, ''s:k'', ''bagus'')', a);

  -- batas level (level selalu mengikuti EXP)
  for t in select * from (values (0,1),(99,1),(100,2),(899,9),(900,10),(99899,999),(99900,1000),(150000,1000)) x(e, l) loop
    update public.profiles set exp = t.e, level = 77 where id = a;
    assert (select level from public.profiles where id = a) = t.l, format('level untuk %s EXP salah', t.e);
  end loop;
  update public.profiles set exp = 0 where id = a;

  perform set_config('request.jwt.claims', json_build_object('sub', a, 'role', 'authenticated')::text, true);
  set local role authenticated;

  -- kolom dan tabel sensitif terkunci
  foreach q in array array[
    format('update public.profiles set exp = 99999 where id = %L', a),
    format('update public.profiles set level = 1000 where id = %L', a),
    format('update public.profiles set is_developer = true where id = %L', a),
    format('insert into public.profiles (id, username, tag_code, is_developer) values (%L, ''x'', ''#1'', true)', gen_random_uuid()),
    format('delete from public.profiles where id = %L', a),
    'select * from private.exp_bonus',
    'delete from private.exp_bonus',
    'delete from private.exp_events',
    'select private.level_for_exp(1)'
  ] loop
    begin
      execute q;
      raise exception 'BOCOR (authenticated): %', q;
    exception when insufficient_privilege then null;
    end;
  end loop;

  -- baca bab: +20, bab yang sama tidak dihitung lagi
  r := public.award_chapter_exp('s', 'k', 'c1');
  assert (r ->> 'awarded')::boolean and (r ->> 'exp')::int = 20, 'EXP bab gagal';
  reset role;
  update private.exp_events set created_at = created_at - interval '2 days' where user_id = a;
  set local role authenticated;
  assert public.award_chapter_exp('s', 'k', 'c1') ->> 'reason' = 'duplicate', 'klaim bab ganda lolos';

  -- rating web: +1000 sekali; ubah dan hapus-lalu-kirim tidak menambah
  r := public.submit_web_review(5, 'mantap');
  assert (r ->> 'awarded')::boolean, 'hadiah rating gagal';
  assert (select exp from public.profiles where id = a) = 1020, 'EXP rating salah';
  assert not (public.submit_web_review(4, null) ->> 'awarded')::boolean, 'klaim rating ganda';
  perform public.delete_app_review();
  assert not (public.submit_web_review(5, null) ->> 'awarded')::boolean, 'hapus lalu rating ulang lolos';
  perform public.submit_app_review(3, null);
  assert (select exp from public.profiles where id = a) = 1020, 'EXP rating berubah';

  -- komentar: +5, jeda 30 detik, hapus tidak mengulang jeda
  execute komen;
  assert (select exp from public.profiles where id = a) = 1025, 'EXP komentar gagal';
  execute komen;
  assert (select exp from public.profiles where id = a) = 1025, 'jeda komentar gagal';
  delete from public.chapter_comments where user_id = a;
  execute komen;
  assert (select exp from public.profiles where id = a) = 1025, 'hapus lalu komentar lolos';

  -- komentar hanya spasi/baris baru tidak berhadiah
  reset role;
  update private.exp_bonus set created_at = created_at - interval '1 minute'
  where user_id = a and event_type = 'komentar';
  set local role authenticated;
  insert into public.chapter_comments (user_id, comic_key, content) values (a, 's:k', E'\n\t\n');
  assert (select exp from public.profiles where id = a) = 1025, 'komentar kosong berhadiah';

  -- batas 10 komentar berhadiah per hari
  reset role;
  delete from private.exp_bonus where user_id = a and event_type = 'komentar';
  insert into private.exp_bonus (user_id, event_type, created_at)
  select a, 'komentar', greatest(hari, now() - interval '1 minute') from generate_series(1, 9);
  set local role authenticated;
  execute komen;
  assert (select exp from public.profiles where id = a) = 1030, 'komentar ke-10 gagal';
  reset role;
  update private.exp_bonus set created_at = greatest(hari, now() - interval '1 minute')
  where user_id = a and event_type = 'komentar';
  set local role authenticated;
  execute komen;
  assert (select exp from public.profiles where id = a) = 1030, 'batas harian komentar gagal';

  -- obrolan global tidak memberi EXP
  insert into public.global_messages (user_id, content) values (a, 'halo');
  assert (select exp from public.profiles where id = a) = 1030, 'obrolan memberi EXP';

  -- Developer: flag tidak bergantung pada EXP
  assert (select is_developer and level = 1 from public.profiles where id = d), 'Developer level 1 gagal';

  -- tamu
  reset role;
  perform set_config('request.jwt.claims', '{"role":"anon"}', true);
  set local role anon;
  foreach q in array array[
    format('update public.profiles set exp = 1 where id = %L', a),
    'select public.submit_web_review(5, null)',
    'select public.award_chapter_exp(''s'', ''k'', ''c9'')',
    komen,
    'select * from private.exp_bonus'
  ] loop
    begin
      execute q;
      raise exception 'BOCOR (anon): %', q;
    exception when insufficient_privilege then null;
    end;
  end loop;
  reset role;
  raise notice 'UJI EXP LULUS';
end $$;
rollback;
