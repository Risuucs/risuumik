-- Jalankan di database uji setelah 0017. Semua data uji dibatalkan oleh ROLLBACK.
begin;
do $$
declare
  a uuid := gen_random_uuid();
  b uuid := gen_random_uuid();
  na int;
  q text;
  r record;
  i int;
begin
  insert into auth.users (id, email, raw_user_meta_data) values
    (a, a || '@uji.local', '{"username":"Sosial Satu","handle":"sosial.a"}'),
    (b, b || '@uji.local', '{"username":"Sosial %","handle":"sosial_b"}');
  select substr(tag_code, 2)::int into na from public.profiles where id = a;

  perform set_config('request.jwt.claims', json_build_object('sub', a, 'role', 'authenticated')::text, true);
  set local role authenticated;
  insert into public.user_follows (follower_id, following_id) values (a, b);

  foreach q in array array[
    format('insert into public.user_follows (follower_id, following_id) values (%L, %L)', b, a),
    format('insert into public.user_follows (follower_id, following_id, created_at) values (%L, %L, now())', a, b),
    format('update public.user_follows set follower_id = %L', b),
    'select * from private.reading_minutes',
    'select * from private.exp_events'
  ] loop
    begin
      execute q;
      raise exception 'BOCOR: %', q;
    exception when insufficient_privilege then null;
    end;
  end loop;
  begin
    insert into public.user_follows (follower_id, following_id) values (a, a);
    raise exception 'LOLOS: ikuti diri sendiri';
  exception when check_violation then null;
  end;
  begin
    insert into public.user_follows (follower_id, following_id) values (a, b);
    raise exception 'LOLOS: ikuti ganda';
  exception when unique_violation then null;
  end;

  -- satu arah: belum teman
  select * into r from public.get_profile_by_tag(na);
  assert r.following = 1 and r.followers = 0 and r.friends = 0 and not r.i_follow, 'satu arah';
  assert (select i_follow and not follows_me from public.list_connections(a, 'following') where id = b), 'daftar mengikuti';
  assert exists (select 1 from public.list_connections(b, 'followers') where id = a), 'daftar pengikut';
  assert not exists (select 1 from public.list_connections(a, 'friends')), 'belum teman';

  -- dibalas: teman
  perform set_config('request.jwt.claims', json_build_object('sub', b, 'role', 'authenticated')::text, true);
  assert (select follows_me and not i_follow from public.get_profile_by_tag(na)), 'ikuti balik';
  insert into public.user_follows (follower_id, following_id) values (b, a);
  assert (select friends = 1 and i_follow and follows_me from public.get_profile_by_tag(na)), 'teman';
  assert exists (select 1 from public.list_connections(a, 'friends') where id = b), 'daftar teman a';
  assert exists (select 1 from public.list_connections(b, 'friends') where id = a), 'daftar teman b';

  -- batal salah satu: teman lepas; milik orang lain tidak bisa dihapus
  delete from public.user_follows where follower_id = a;
  assert exists (select 1 from public.user_follows where follower_id = a), 'menghapus ikuti orang lain';
  delete from public.user_follows where follower_id = b;
  assert (select friends = 0 and followers = 0 from public.get_profile_by_tag(na)), 'teman tidak lepas';

  -- cari
  assert (select id from public.search_members('#' || na) limit 1) = a, 'cari #nomor';
  assert (select id from public.search_members(na::text) limit 1) = a, 'cari nomor';
  assert (select id from public.search_members('@sosial.a') limit 1) = a, 'cari handle';
  assert exists (select 1 from public.search_members('sosial satu') where id = a), 'cari nama';
  assert (select count(*) from public.search_members('%')) = 1, 'wildcard tidak di-escape';
  assert (select count(*) from public.search_members('')) = 0 and (select count(*) from public.search_members('#')) = 0, 'kosong';

  -- tamu: bisa melihat, tidak bisa mengikuti
  reset role;
  insert into private.reading_minutes (user_id, minutes) values (a, 7);
  insert into public.reading_history (user_id, source_id, comic_slug, comic_title, chapter_slug) values (a, 's', 'rahasia', 'Judul Rahasia', '1');
  perform set_config('request.jwt.claims', '{"role":"anon"}', true);
  set local role anon;
  assert (select minutes = 7 and comics = 1 and chapters = 0 from public.get_public_reading_stats(a)), 'statistik publik';
  assert exists (select 1 from public.get_profile_by_tag(na) where not i_follow), 'profil tamu';
  begin
    insert into public.user_follows (follower_id, following_id) values (a, b);
    raise exception 'BOCOR: tamu mengikuti';
  exception when insufficient_privilege then null;
  end;
  begin
    perform count(*) from public.reading_history where user_id = a;
    assert (select count(*) from public.reading_history where user_id = a) = 0, 'riwayat bocor';
  exception when insufficient_privilege then null;
  end;

  -- batas 60 per jam
  reset role;
  perform set_config('request.jwt.claims', json_build_object('sub', a, 'role', 'authenticated')::text, true);
  set local role authenticated;
  begin
    for i in 1..61 loop
      delete from public.user_follows where follower_id = a;
      insert into public.user_follows (follower_id, following_id) values (a, b);
    end loop;
    raise exception 'LOLOS: tanpa batas';
  exception when raise_exception then
    assert sqlerrm = 'ikuti_terlalu_sering', sqlerrm;
  end;
  reset role;
  raise notice 'UJI SOSIAL LULUS';
end $$;
rollback;
