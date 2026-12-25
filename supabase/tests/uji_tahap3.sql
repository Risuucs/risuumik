-- Jalankan seluruh file di SQL Editor setelah 0009.
-- Lulus = selesai tanpa error. Semua data uji dibatalkan oleh ROLLBACK.
begin;
do $$
declare
  a uuid := gen_random_uuid();
  b uuid := gen_random_uuid();
  n int;
  q text;
  kirim text;
  lapor text;
begin
  insert into auth.users (id, email) values (a, a || '@uji.local'), (b, b || '@uji.local');
  kirim := format('insert into public.global_messages (user_id, content) values (%L, ''halo'')', a);
  lapor := format('insert into public.bug_reports (user_id, category, description, app_version) '
    'values (%L, ''bug'', %L, ''0.1.0+1'')', a, 'uji laporan ' || a);

  -- sebagai user A
  perform set_config('request.jwt.claims', json_build_object('sub', a, 'role', 'authenticated')::text, true);
  set local role authenticated;

  -- jeda 3 detik
  execute kirim;
  begin
    execute kirim;
    raise exception 'jeda 3 detik tidak jalan';
  exception when raise_exception then
    if sqlerrm <> 'chat_terlalu_cepat' then raise; end if;
  end;

  -- hapus lalu kirim tetap dibatasi
  delete from public.global_messages where user_id = a;
  get diagnostics n = row_count;
  assert n = 1, 'A tidak bisa hapus pesan sendiri';
  begin
    execute kirim;
    raise exception 'batas bisa diakali dengan hapus';
  exception when raise_exception then
    if sqlerrm <> 'chat_terlalu_cepat' then raise; end if;
  end;

  -- batas akun A tidak mengenai akun B
  perform set_config('request.jwt.claims', json_build_object('sub', b, 'role', 'authenticated')::text, true);
  insert into public.global_messages (user_id, content) values (b, 'halo dari B');
  perform set_config('request.jwt.claims', json_build_object('sub', a, 'role', 'authenticated')::text, true);

  -- lolos setelah jeda lewat
  reset role;
  update private.send_events set created_at = created_at - interval '4 seconds' where user_id = a;
  set local role authenticated;
  execute kirim;

  -- 20 per menit
  reset role;
  delete from private.send_events where user_id = a;
  insert into private.send_events (user_id, kind, created_at)
  select a, 'chat', clock_timestamp() - make_interval(secs => 4 + g * 2)
  from generate_series(1, 20) g;
  set local role authenticated;
  begin
    execute kirim;
    raise exception 'batas 20 per menit tidak jalan';
  exception when raise_exception then
    if sqlerrm <> 'chat_batas_menit' then raise; end if;
  end;
  reset role;
  update private.send_events set created_at = created_at - interval '60 seconds' where user_id = a;
  set local role authenticated;
  execute kirim;

  -- pesan kosong
  begin
    insert into public.global_messages (user_id, content) values (a, E' \n\t ');
    raise exception 'pesan kosong lolos';
  exception when raise_exception then
    if sqlerrm <> 'pesan_kosong' then raise; end if;
  end;

  -- 3 laporan per jam
  for i in 1..3 loop
    execute lapor;
  end loop;
  begin
    execute lapor;
    raise exception 'batas laporan tidak jalan';
  exception when raise_exception then
    if sqlerrm <> 'laporan_batas_jam' then raise; end if;
  end;
  reset role;
  update private.send_events set created_at = created_at - interval '61 minutes'
  where user_id = a and kind = 'laporan';
  set local role authenticated;
  execute lapor;

  -- isi tidak valid
  foreach q in array array[
    format('insert into public.bug_reports (user_id, category, description, app_version) values (%L, ''bug'', ''   pendek   '', ''1'')', a),
    format('insert into public.bug_reports (user_id, category, description, app_version) values (%L, ''x'', ''deskripsi cukup panjang'', ''1'')', a),
    format('insert into public.bug_reports (user_id, category, description, app_version) values (%L, ''bug'', repeat(''a'', 1001), ''1'')', a),
    format('insert into public.bug_reports (user_id, category, description, app_version) values (%L, ''bug'', ''deskripsi cukup panjang'', repeat(''1'', 21))', a)
  ] loop
    begin
      execute q;
      raise exception 'LOLOS: %', q;
    exception when check_violation then null;
    end;
  end loop;

  -- izin user login
  foreach q in array array[
    'select * from public.bug_reports',
    'update public.bug_reports set category = ''akun''',
    'delete from public.bug_reports',
    'select * from private.send_events',
    'delete from private.send_events',
    format('insert into public.bug_reports (id, user_id, category, description, app_version) values (gen_random_uuid(), %L, ''bug'', ''deskripsi cukup panjang'', ''1'')', a),
    format('insert into public.bug_reports (user_id, category, description, app_version, created_at) values (%L, ''bug'', ''deskripsi cukup panjang'', ''1'', now())', a),
    format('insert into public.bug_reports (user_id, category, description, app_version) values (%L, ''bug'', ''deskripsi cukup panjang'', ''1'')', b)
  ] loop
    begin
      execute q;
      raise exception 'BOCOR (authenticated): %', q;
    exception when insufficient_privilege then null;
    end;
  end loop;

  -- sebagai tamu
  reset role;
  perform set_config('request.jwt.claims', '{"role":"anon"}', true);
  set local role anon;
  foreach q in array array['select * from public.bug_reports', lapor, kirim] loop
    begin
      execute q;
      raise exception 'BOCOR (anon): %', q;
    exception when insufficient_privilege then null;
    end;
  end loop;

  -- akun dihapus: laporan tetap ada
  reset role;
  delete from auth.users where id = a;
  select count(*) into n from public.bug_reports
  where description = 'uji laporan ' || a and user_id is null;
  assert n = 4, 'laporan hilang saat akun dihapus';

  raise notice 'SEMUA UJI LULUS';
end $$;
rollback;
