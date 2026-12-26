-- 0010: ulasan dari aplikasi. Jalankan seluruh file di SQL Editor setelah 0009.
-- Ulasan lama tetap ada dan ditandai 'web'.
begin;

alter table public.app_reviews
  add column source text not null default 'web' check (source in ('web', 'app')),
  add column updated_at timestamptz;
update public.app_reviews set updated_at = created_at;
alter table public.app_reviews
  alter column updated_at set default now(),
  alter column updated_at set not null,
  add constraint app_reviews_komentar_app
    check (source <> 'app' or comment is null or length(comment) <= 300);

-- satu akun, satu ulasan
create unique index app_reviews_satu_per_akun
  on public.app_reviews (user_id) where user_id is not null;

-- Klien tetap tidak bisa menulis tabel langsung. Lewat fungsi ini user_id,
-- nama, dan source ditentukan database, jadi tidak bisa dipalsukan.
create function public.submit_app_review(p_rating int, p_comment text default null)
returns void language plpgsql security definer set search_path = '' as $$
declare
  v_uid uuid := auth.uid();
  v_name text;
  v_comment text := nullif(btrim(coalesce(p_comment, ''), E' \t\r\n'), '');
begin
  if v_uid is null then
    raise exception 'harus_login' using errcode = '42501';
  end if;
  if p_rating is null or p_rating not between 1 and 5 then
    raise exception 'rating_tidak_sah';
  end if;
  if length(v_comment) > 300 then
    raise exception 'komentar_terlalu_panjang';
  end if;
  if not public.check_rate_limit('app_review', v_uid::text, 10, 3600) then
    raise exception 'ulasan_terlalu_sering';
  end if;
  select username into strict v_name from public.profiles where id = v_uid;
  insert into public.app_reviews (user_id, reviewer_name, rating, comment, source)
  values (v_uid, v_name, p_rating, v_comment, 'app')
  on conflict (user_id) where user_id is not null do update set
    reviewer_name = excluded.reviewer_name,
    rating = excluded.rating,
    comment = excluded.comment,
    source = 'app',
    updated_at = now();
end $$;

create function public.my_app_review()
returns table (rating int, comment text)
language sql stable security definer set search_path = '' as $$
  select r.rating, r.comment from public.app_reviews r where r.user_id = auth.uid();
$$;

create function public.delete_app_review()
returns void language sql security definer set search_path = '' as $$
  delete from public.app_reviews where user_id = auth.uid();
$$;

-- Daftar publik: hanya data profil yang aman, tanpa user_id dan email.
create function public.list_reviews(p_limit int default 500)
returns table (
  id uuid, name text, username text, avatar_url text,
  rating int, comment text, verified boolean, created_at timestamptz
)
language sql stable security definer set search_path = '' as $$
  select r.id, coalesce(p.username, r.reviewer_name), p.username, p.avatar_url,
         r.rating, r.comment, p.id is not null, r.created_at
  from public.app_reviews r
  left join public.profiles p on p.id = r.user_id and r.source = 'app'
  order by r.updated_at desc
  limit least(greatest(p_limit, 1), 500);
$$;

revoke execute on function public.submit_app_review(int, text) from public, anon, authenticated;
revoke execute on function public.my_app_review() from public, anon, authenticated;
revoke execute on function public.delete_app_review() from public, anon, authenticated;
revoke execute on function public.list_reviews(int) from public, anon, authenticated;
grant execute on function public.submit_app_review(int, text) to authenticated;
grant execute on function public.my_app_review() to authenticated;
grant execute on function public.delete_app_review() to authenticated;
grant execute on function public.list_reviews(int) to anon, authenticated, service_role;

commit;
