-- Jalankan setelah 0015. Lulus = selesai tanpa error. Data uji dibatalkan.
begin;
-- paksa plpgsql memeriksa ulang hak akses di transaksi ini (lihat uji_rls.sql)
alter function private.set_level() set search_path = '';
do $$
declare
  dev uuid := gen_random_uuid();
  dev2 uuid := gen_random_uuid();
  u uuid := gen_random_uuid();
  msg uuid;
  com uuid;
  rev uuid;
  q text;
  n int;
begin
  insert into auth.users (id, email) values
    (dev, dev || '@uji.local'), (dev2, dev2 || '@uji.local'), (u, u || '@uji.local');
  update public.profiles set is_developer = true where id in (dev, dev2);
  update public.profiles set username = 'Keyy_uji' where id = u;

  -- user biasa: kirim konten, lalu ditolak di semua fungsi admin
  perform set_config('request.jwt.claims', json_build_object('sub', u, 'role', 'authenticated')::text, true);
  set local role authenticated;
  insert into public.global_messages (user_id, content) values (u, 'pesan uji');
  insert into public.chapter_comments (user_id, comic_key, content) values (u, 'mangadex:uji', 'komentar uji');
  perform public.submit_web_review(5, 'bagus');
  assert not (select is_banned from public.my_ban_status()), 'belum diblokir';
  foreach q in array array[
    'select * from public.admin_search_users()',
    format('select public.admin_adjust_exp(%L, 10)', u),
    format('select public.admin_delete_message(%L)', gen_random_uuid()),
    format('select public.admin_delete_comment(%L)', gen_random_uuid()),
    format('select public.admin_delete_review(%L)', gen_random_uuid()),
    format('select public.admin_ban_user(%L)', dev),
    format('select public.admin_unban_user(%L)', u),
    'select * from public.admin_list_logs()',
    'select * from private.user_bans',
    'select * from private.moderation_logs',
    'update public.profiles set exp = 999999',
    'update public.profiles set is_developer = true'
  ] loop
    begin
      execute q;
      raise exception 'BOCOR (user biasa): %', q;
    exception when insufficient_privilege then null;
    end;
  end loop;

  reset role;
  select id into strict msg from public.global_messages where user_id = u;
  select id into strict com from public.chapter_comments where user_id = u;
  select id into strict rev from public.app_reviews where user_id = u;

  -- Developer
  perform set_config('request.jwt.claims', json_build_object('sub', dev, 'role', 'authenticated')::text, true);
  set local role authenticated;

  assert (select count(*) from public.admin_search_users('keyy_u')) = 1, 'cari nama';
  assert (select count(*) from public.admin_search_users('%')) = 0, 'wildcard tidak di-escape';
  foreach q in array array[
    'update public.profiles set exp = 5 where id = auth.uid()',
    'update public.profiles set level = 1000 where id = auth.uid()'
  ] loop
    begin
      execute q;
      raise exception 'BOCOR (developer lewat REST): %', q;
    exception when insufficient_privilege then null;
    end;
  end loop;

  assert (public.admin_adjust_exp(u, 100000, 'hadiah') ->> 'level')::int = 1000, 'level tidak naik';
  perform public.admin_adjust_exp(u, -100000);
  perform public.admin_adjust_exp(u, -100000);
  assert (select exp = 0 and level = 1 from public.admin_search_users('Keyy_uji')), 'exp minus';
  foreach n in array array[0, 100001, -100001] loop
    begin
      perform public.admin_adjust_exp(u, n);
      raise exception 'delta % lolos', n;
    exception when invalid_parameter_value then null;
    end;
  end loop;

  perform public.admin_delete_message(msg, 'spam');
  perform public.admin_delete_comment(com);
  perform public.admin_delete_review(rev);
  begin
    perform public.admin_delete_message(msg);
    raise exception 'hapus ganda lolos';
  exception when no_data_found then null;
  end;

  foreach q in array array[dev::text, dev2::text] loop
    begin
      perform public.admin_ban_user(q::uuid, 1);
      raise exception 'developer bisa diblokir';
    exception when insufficient_privilege then
      assert sqlerrm = 'tidak_bisa_blokir_developer', sqlerrm;
    end;
  end loop;
  begin
    perform public.admin_ban_user(u, 8761);
    raise exception 'durasi lolos';
  exception when invalid_parameter_value then null;
  end;
  perform public.admin_ban_user(u, 24, 'spam');
  assert (select is_banned and banned_until > now() from public.admin_search_users('', 50, true) where id = u), 'daftar blokir';

  reset role;
  assert not exists (select 1 from public.global_messages where id = msg), 'pesan masih ada';
  assert not exists (select 1 from public.chapter_comments where id = com), 'komentar masih ada';
  assert not exists (select 1 from public.app_reviews where id = rev), 'ulasan masih ada';
  assert (select count(*) from private.exp_bonus where user_id = u and event_type = 'rating_web') = 1, 'bonus hilang';
  delete from private.send_events where user_id = u; -- lewati jeda chat 3 detik

  -- akun diblokir
  perform set_config('request.jwt.claims', json_build_object('sub', u, 'role', 'authenticated')::text, true);
  set local role authenticated;
  assert (select is_banned and reason = 'spam' from public.my_ban_status()), 'status blokir';
  foreach q in array array[
    format('insert into public.global_messages (user_id, content) values (%L, ''x'')', u),
    format('insert into public.chapter_comments (user_id, comic_key, content) values (%L, ''m:u'', ''x'')', u),
    'select public.submit_app_review(5, ''x'')',
    'select public.submit_web_review(5, ''x'')'
  ] loop
    begin
      execute q;
      raise exception 'blokir tembus: %', q;
    exception when insufficient_privilege then
      assert sqlerrm = 'akun_diblokir', q || ' -> ' || sqlerrm;
    end;
  end loop;
  perform 1 from public.chapter_comments;
  update public.profiles set username = 'Keyy_baru', pet_name = 'Tupai', avatar_url = 'https://contoh.example/a.jpg' where id = u;

  -- blokir kedaluwarsa tidak berlaku
  reset role;
  update private.user_bans set banned_until = now() - interval '1 second' where user_id = u;
  set local role authenticated;
  assert not (select is_banned from public.my_ban_status()), 'kedaluwarsa masih aktif';
  insert into public.chapter_comments (user_id, comic_key, content) values (u, 'm:u', 'setelah kedaluwarsa');

  -- permanen lalu dibuka
  perform set_config('request.jwt.claims', json_build_object('sub', dev, 'role', 'authenticated')::text, true);
  perform public.admin_ban_user(u);
  perform public.admin_unban_user(u, 'sudah minta maaf');
  perform set_config('request.jwt.claims', json_build_object('sub', u, 'role', 'authenticated')::text, true);
  insert into public.global_messages (user_id, content) values (u, 'kembali');
  insert into public.chapter_comments (user_id, comic_key, content) values (u, 'm:u', 'kembali');
  perform public.submit_web_review(4, 'kembali');

  perform set_config('request.jwt.claims', json_build_object('sub', dev, 'role', 'authenticated')::text, true);
  assert (select count(distinct action) from public.admin_list_logs(100) where actor_name is not null) = 6, 'log tidak lengkap';
  reset role;
  assert (select count(*) from private.moderation_logs where actor_id = dev) = 9, 'jumlah log';

  set local role anon;
  foreach q in array array['select * from public.my_ban_status()', 'select * from public.admin_list_logs()'] loop
    begin
      execute q;
      raise exception 'BOCOR (anon): %', q;
    exception when insufficient_privilege then null;
    end;
  end loop;
  reset role;
  raise notice 'UJI ADMIN LULUS';
end $$;
rollback;
