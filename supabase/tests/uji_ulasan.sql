-- Jalankan setelah 0014. Lulus = selesai tanpa error. Data uji dibatalkan.
begin;
do $$
declare
  a uuid := gen_random_uuid();
  n int;
  q text;
begin
  insert into auth.users (id, email) values (a, a || '@uji.local');
  perform set_config('request.jwt.claims', json_build_object('sub', a, 'role', 'authenticated')::text, true);
  set local role authenticated;

  perform public.submit_app_review(4, 'bagus');
  perform public.submit_app_review(5, '  ');
  assert (select rating from public.my_app_review()) = 5, 'edit gagal';
  assert (select comment from public.my_app_review()) is null, 'komentar kosong';
  assert (select count(*) from public.list_reviews() where username = 'Pembaca' and verified) >= 1, 'tidak terverifikasi';

  foreach q in array array[
    'update public.app_reviews set rating = 1',
    'insert into public.app_reviews (reviewer_name, rating, source) values (''x'', 5, ''app'')'
  ] loop
    begin
      execute q;
      raise exception 'BOCOR (authenticated): %', q;
    exception when insufficient_privilege then null;
    end;
  end loop;
  begin
    perform public.submit_app_review(5, repeat('x', 301));
    raise exception 'komentar 301 lolos';
  exception when raise_exception then
    if sqlerrm <> 'komentar_terlalu_panjang' then raise; end if;
  end;

  reset role;
  assert (select count(*) from public.app_reviews where user_id = a) = 1, 'duplikat';

  -- ulasan akun membawa level dan gelar; ulasan tamu null
  update public.profiles set exp = 900, is_developer = true where id = a;
  insert into public.app_reviews (reviewer_name, rating, source) values ('Tamu uji', 3, 'web');
  assert exists (select 1 from public.list_reviews() l
                 where l.username = 'Pembaca' and l.level = 10 and l.is_developer), 'level/gelar akun';
  assert exists (select 1 from public.list_reviews() l
                 where l.name = 'Tamu uji' and not l.verified
                   and l.level is null and l.is_developer is null), 'tamu dapat gelar';
  assert not exists (select 1 from public.list_reviews() l
                     where to_jsonb(l) ?| array['user_id', 'email']), 'user_id/email terbuka';

  perform set_config('request.jwt.claims', '{"role":"anon"}', true);
  set local role anon;
  perform * from public.list_reviews();
  foreach q in array array[
    'select public.submit_app_review(5, null)',
    'select public.delete_app_review()',
    'select user_id from public.app_reviews'
  ] loop
    begin
      execute q;
      raise exception 'BOCOR (anon): %', q;
    exception when insufficient_privilege then null;
    end;
  end loop;
  reset role;
  raise notice 'UJI ULASAN LULUS';
end $$;
rollback;
