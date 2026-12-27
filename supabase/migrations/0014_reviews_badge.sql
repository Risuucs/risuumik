-- 0014: ulasan akun ikut mengembalikan level dan gelar Developer.
-- Jalankan seluruh file sekali di SQL Editor setelah 0013.
--
-- Kolom RETURNS TABLE tidak bisa diubah dengan `create or replace`, jadi fungsi
-- dibuat ulang dalam satu transaksi. Kolom lama tidak berubah (dipakai aplikasi
-- Android). Ulasan tamu (`source = 'web'`) mendapat null. user_id dan email
-- tetap tidak dikembalikan.
begin;

drop function public.list_reviews(int);

create function public.list_reviews(p_limit int default 500)
returns table (
  id uuid, name text, username text, avatar_url text,
  rating int, comment text, verified boolean, created_at timestamptz,
  level int, is_developer boolean
)
language sql stable security definer set search_path = '' as $$
  select r.id, coalesce(p.username, r.reviewer_name), p.username, p.avatar_url,
         r.rating, r.comment, p.id is not null, r.created_at,
         p.level, p.is_developer
  from public.app_reviews r
  left join public.profiles p on p.id = r.user_id and r.source = 'app'
  order by r.updated_at desc
  limit least(greatest(p_limit, 1), 500);
$$;

revoke execute on function public.list_reviews(int) from public, anon, authenticated;
grant execute on function public.list_reviews(int) to anon, authenticated, service_role;

commit;
