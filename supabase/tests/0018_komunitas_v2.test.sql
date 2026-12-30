-- Jalankan di database uji setelah 0018. Lulus = selesai tanpa error. Data uji dibatalkan.
begin;
do $$
declare
  dev uuid := gen_random_uuid();
  u1 uuid := gen_random_uuid();
  u2 uuid := gen_random_uuid();
  ann uuid;
  msg1 uuid;
  msg2 uuid;
  res jsonb;
  q text;
begin
  insert into auth.users (id, email, raw_user_meta_data) values
    (dev, dev || '@uji.local', '{"username":"Dev Uji","handle":"devuji"}'),
    (u1, u1 || '@uji.local', '{"username":"Member Satu","handle":"membersatu"}'),
    (u2, u2 || '@uji.local', '{"username":"Member Dua","handle":"memberdua"}');

  update public.profiles set is_developer = true, exp = 999999 where id = dev;
  update public.profiles set exp = 500000 where id = u1;
  update public.profiles set exp = 400000 where id = u2;

  -- 1. Developer membuat, edit, pin pengumuman; URL non-https ditolak
  perform set_config('request.jwt.claims', json_build_object('sub', dev, 'role', 'authenticated')::text, true);
  set local role authenticated;

  insert into public.community_announcements (author_id, title, content, image_url, is_pinned)
  values (dev, 'Pengumuman Uji', 'Isi pengumuman penting.', 'https://contoh.example/banner.jpg', true)
  returning id into ann;

  update public.community_announcements
  set title = 'Pengumuman Diperbarui', updated_at = now()
  where id = ann;

  begin
    insert into public.community_announcements (author_id, title, content, image_url)
    values (dev, 'URL Tidak Aman', 'Isi', 'http://contoh.example/a.jpg');
    raise exception 'LOLOS: image_url http';
  exception when check_violation then null;
  end;

  -- 2. Non-developer ditolak mutasi pengumuman & reaksi langsung
  perform set_config('request.jwt.claims', json_build_object('sub', u1, 'role', 'authenticated')::text, true);

  foreach q in array array[
    format('insert into public.community_announcements (author_id, title, content) values (%L, ''Hack'', ''Isi'')', u1),
    format('insert into public.announcement_reactions (announcement_id, user_id, emoji) values (%L, %L, ''👍'')', ann, u1),
    format('delete from public.announcement_reactions where announcement_id = %L', ann)
  ] loop
    begin
      execute q;
      raise exception 'BOCOR (non-dev): %', q;
    exception when insufficient_privilege then null;
    end;
  end loop;

  -- UPDATE & DELETE pengumuman di RLS menyaring baris (0 baris terpengaruh, data tetap utuh)
  update public.community_announcements set title = 'Hack' where id = ann;
  assert (select title = 'Pengumuman Diperbarui' from public.community_announcements where id = ann), 'non-dev gagal update pengumuman';

  delete from public.community_announcements where id = ann;
  assert exists (select 1 from public.community_announcements where id = ann), 'non-dev gagal hapus pengumuman';

  -- Non-dev bisa membaca pengumuman
  assert exists (select 1 from public.community_announcements where id = ann and is_pinned), 'non-dev baca pengumuman';

  -- 3. Toggle reaksi idempoten + validasi emoji/id
  res := public.toggle_announcement_reaction(ann, '🔥');
  assert (res ->> 'active')::boolean = true and (res ->> 'count')::int = 1, 'toggle on';
  res := public.toggle_announcement_reaction(ann, '🔥');
  assert (res ->> 'active')::boolean = false and (res ->> 'count')::int = 0, 'toggle off';

  begin
    perform public.toggle_announcement_reaction(ann, '💀');
    raise exception 'LOLOS: emoji tidak sah';
  exception when invalid_parameter_value then null;
  end;

  begin
    perform public.toggle_announcement_reaction(gen_random_uuid(), '👍');
    raise exception 'LOLOS: pengumuman tidak ada';
  exception when no_data_found then null;
  end;

  -- 4. Reply & slow mode 10 detik untuk non-developer
  insert into public.global_messages (user_id, content)
  values (u1, 'Pesan pertama')
  returning id into msg1;

  -- Simulasikan >3 detik lewat limit_send tapi <10 detik untuk slow mode
  reset role;
  delete from private.send_events where user_id = u1;
  update public.global_messages set created_at = now() - interval '5 seconds' where id = msg1;

  perform set_config('request.jwt.claims', json_build_object('sub', u1, 'role', 'authenticated')::text, true);
  set local role authenticated;
  begin
    insert into public.global_messages (user_id, content) values (u1, 'Terlalu cepat');
    raise exception 'LOLOS: slow mode tidak menahan';
  exception when raise_exception then
    assert sqlerrm = 'slow_mode_active', sqlerrm;
  end;

  -- Setelah >10 detik, kirim balasan berhasil
  reset role;
  update public.global_messages set created_at = now() - interval '11 seconds' where id = msg1;
  perform set_config('request.jwt.claims', json_build_object('sub', u1, 'role', 'authenticated')::text, true);
  set local role authenticated;
  insert into public.global_messages (user_id, content, reply_to_id)
  values (u1, 'Balasan setelah 10 detik', msg1)
  returning id into msg2;
  assert (select reply_to_id = msg1 from public.global_messages where id = msg2), 'reply_to_id tersimpan';

  -- Hapus pesan asal -> reply_to_id menjadi null
  reset role;
  delete from public.global_messages where id = msg1;
  assert (select reply_to_id is null from public.global_messages where id = msg2), 'on delete set null';

  -- Developer melewati slow mode (<10 detik tetap lolos)
  perform set_config('request.jwt.claims', json_build_object('sub', dev, 'role', 'authenticated')::text, true);
  set local role authenticated;
  insert into public.global_messages (user_id, content) values (dev, 'Dev pesan 1') returning id into msg1;
  reset role;
  delete from private.send_events where user_id = dev;
  update public.global_messages set created_at = now() - interval '5 seconds' where id = msg1;
  perform set_config('request.jwt.claims', json_build_object('sub', dev, 'role', 'authenticated')::text, true);
  set local role authenticated;
  insert into public.global_messages (user_id, content) values (dev, 'Dev pesan 2 cepat');

  -- 5. Banned user ditolak reaksi & chat
  perform public.admin_ban_user(u2, 24, 'uji ban');
  perform set_config('request.jwt.claims', json_build_object('sub', u2, 'role', 'authenticated')::text, true);
  foreach q in array array[
    format('select public.toggle_announcement_reaction(%L, ''👍'')', ann),
    format('insert into public.global_messages (user_id, content) values (%L, ''pesan banned'')', u2)
  ] loop
    begin
      execute q;
      raise exception 'BOCOR (banned): %', q;
    exception when insufficient_privilege then
      assert sqlerrm = 'akun_diblokir', q || ' -> ' || sqlerrm;
    end;
  end loop;

  -- 6. Leaderboard Top EXP (exclude dev vs include dev & rank saya)
  assert (select user_id from public.get_exp_leaderboard(15, 0, false) limit 1) = u1, 'dev tidak boleh di podium default';
  assert (select user_id from public.get_exp_leaderboard(15, 0, true) limit 1) = dev, 'dev ikut saat include_dev=true';
  assert (select rank from public.get_my_leaderboard_rank(false)) = 2, 'peringkat u2 tanpa dev';
  assert (select rank from public.get_my_leaderboard_rank(true)) = 3, 'peringkat u2 dengan dev';

  perform set_config('request.jwt.claims', json_build_object('sub', dev, 'role', 'authenticated')::text, true);
  assert not exists (select 1 from public.get_my_leaderboard_rank(false)), 'dev tidak punya rank saat exclude dev';
  assert (select rank from public.get_my_leaderboard_rank(true)) = 1, 'dev rank 1 saat include dev';

  -- 7. Tamu (anon): boleh baca pengumuman & leaderboard, ditolak mutasi
  reset role;
  perform set_config('request.jwt.claims', '{"role":"anon"}', true);
  set local role anon;
  assert exists (select 1 from public.community_announcements where id = ann), 'anon baca pengumuman';
  assert exists (select 1 from public.get_exp_leaderboard(5, 0, false)), 'anon baca leaderboard';
  foreach q in array array[
    format('select public.toggle_announcement_reaction(%L, ''👍'')', ann),
    'select * from public.get_my_leaderboard_rank(false)'
  ] loop
    begin
      execute q;
      raise exception 'BOCOR (anon): %', q;
    exception when insufficient_privilege then null;
    end;
  end loop;

  -- Developer bisa menghapus pengumuman
  reset role;
  perform set_config('request.jwt.claims', json_build_object('sub', dev, 'role', 'authenticated')::text, true);
  set local role authenticated;
  delete from public.community_announcements where id = ann;
  assert not exists (select 1 from public.community_announcements where id = ann), 'dev hapus pengumuman';

  reset role;
  raise notice 'UJI KOMUNITAS V2 LULUS';
end $$;
rollback;
