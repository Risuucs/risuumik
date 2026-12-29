-- Jalankan di database uji setelah 0016. Semua data uji dibatalkan oleh ROLLBACK.
begin;
do $$
declare
  a uuid := gen_random_uuid();
  b uuid := gen_random_uuid();
  c uuid := gen_random_uuid();
  ta int; tb int;
  q text;
begin
  -- pendaftaran: Nama apa adanya, handle unik, nomor urut
  insert into auth.users (id, email, raw_user_meta_data) values
    (a, a || '@uji.local', '{"username":"Paduka Uji"}'),
    (b, b || '@uji.local', '{"username":"paduka uji"}'),
    (c, c || '@uji.local', '{"username":"é","handle":"Pilihan.Ku"}');
  assert (select username = 'Paduka Uji' and handle = 'padukauji' from public.profiles where id = a), 'akun a';
  assert (select username = 'paduka uji' and handle = 'padukauji2' from public.profiles where id = b), 'bentrok';
  assert (select username = 'é' and handle = 'pilihan.ku' from public.profiles where id = c), 'handle metadata';
  select substr(tag_code, 2)::int into ta from public.profiles where id = a;
  select substr(tag_code, 2)::int into tb from public.profiles where id = b;
  assert tb = ta + 1, 'nomor tidak berurutan';
  assert not exists (select 1 from public.profiles where tag_code !~ '^#[1-9][0-9]*$'), 'ada tag lama';

  -- nomor akun terhapus tidak dipakai ulang
  delete from auth.users where id = c;
  insert into auth.users (id, email) values (c, c || '@uji.local');
  assert (select substr(tag_code, 2)::int = tb + 2 from public.profiles where id = c), 'nomor dipakai ulang';

  perform set_config('request.jwt.claims', json_build_object('sub', a, 'role', 'authenticated')::text, true);
  set local role authenticated;
  update public.profiles set username = 'Nama Baru', handle = 'nama.baru_1' where id = a;
  assert (select username = 'Nama Baru' and handle = 'nama.baru_1' from public.profiles where id = a), 'ubah gagal';

  begin
    update public.profiles set handle = 'Ada Spasi' where id = a;
    raise exception 'LOLOS: handle tidak sah';
  exception when check_violation then null;
  end;
  begin
    update public.profiles set handle = 'padukauji2' where id = a;
    raise exception 'LOLOS: handle kembar';
  exception when unique_violation then null;
  end;

  -- APK: Nama berspasi dan pet_name tetap tersimpan, handle tidak ikut berubah
  update public.profiles set username = 'Raja Uji', pet_name = 'Momo' where id = a;
  assert (select username = 'Raja Uji' and handle = 'nama.baru_1' from public.profiles where id = a), 'APK';

  foreach q in array array[
    format('update public.profiles set tag_code = ''#999999'' where id = %L', a),
    'select nextval(''private.user_tag_seq'')'
  ] loop
    begin
      execute q;
      raise exception 'BOCOR: %', q;
    exception when insufficient_privilege then null;
    end;
  end loop;

  perform public.submit_app_review(5, 'uji handle');
  assert exists (select 1 from public.list_reviews() where name = 'Raja Uji' and username = 'Raja Uji'
                 and handle = 'nama.baru_1' and tag_code = '#' || ta), 'ulasan tanpa handle/tag';

  reset role;
  update public.profiles set is_developer = true where id = b;
  perform set_config('request.jwt.claims', json_build_object('sub', b, 'role', 'authenticated')::text, true);
  set local role authenticated;
  assert (select tag_code from public.admin_search_users('#' || ta) limit 1) = '#' || ta, 'tag persis tidak di atas';
  assert exists (select 1 from public.admin_search_users('@nama.baru') where id = a and handle = 'nama.baru_1'), 'cari handle';
  reset role;
  raise notice 'UJI PROFIL ID URUT LULUS';
end $$;
rollback;
