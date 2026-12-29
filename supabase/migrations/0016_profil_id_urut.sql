-- 0016: nomor akun berurutan dan @handle.
-- Jalankan seluruh file sekali di SQL Editor setelah 0015.
--
-- username tetap berisi Nama (boleh spasi) dan tidak ditulis ulang, karena
-- aplikasi Android membaca dan menyimpannya. pet_name juga tetap ada.
begin;

-- Pendaftaran menunggu sampai penomoran ulang selesai.
lock table public.profiles in share row exclusive mode;

alter table public.profiles add column handle text;

-- Dasar @handle dari teks bebas: huruf kecil, angka, titik, garis bawah, 3-24.
create function private.handle_base(p_text text) returns text
language sql immutable set search_path = '' as $$
  select case when length(h) >= 3 then h else 'pembaca' end
  from (select left(regexp_replace(lower(coalesce(p_text, '')), '[^a-z0-9._]', '', 'g'), 24) as h) x;
$$;
revoke execute on function private.handle_base(text) from public, anon, authenticated;

-- Akun tertua mendapat handle bersih; yang bentrok diberi angka.
do $$
declare
  r record;
  v_handle text;
  v_taken text[] := '{}';
  n int;
begin
  for r in select id, username from public.profiles order by created_at, id loop
    v_handle := private.handle_base(r.username);
    n := 1;
    while v_handle = any (v_taken) loop
      n := n + 1;
      v_handle := left(private.handle_base(r.username), 24 - length(n::text)) || n;
    end loop;
    v_taken := v_taken || v_handle;
    update public.profiles set handle = v_handle where id = r.id;
  end loop;
end $$;

alter table public.profiles
  alter column handle set not null,
  add constraint profiles_handle_check check (handle ~ '^[a-z0-9._]{3,24}$');
create unique index profiles_handle_unik on public.profiles (lower(handle));

-- Nomor urut: dua langkah agar tidak melanggar unique di tengah jalan.
update public.profiles set tag_code = 'sementara-' || id;
update public.profiles p set tag_code = '#' || x.n
from (select id, row_number() over (order by created_at, id) as n from public.profiles) x
where p.id = x.id;

create sequence private.user_tag_seq;
revoke all on sequence private.user_tag_seq from public, anon, authenticated;
select setval('private.user_tag_seq', count(*) + 1, false) from public.profiles;

-- Handle diambil dari metadata 'handle' bila ada, selain itu dari Nama.
create or replace function private.handle_new_user() returns trigger
language plpgsql security definer set search_path = '' as $$
declare
  v_name text := coalesce(nullif(btrim(left(new.raw_user_meta_data ->> 'username', 30)), ''), 'Pembaca');
  v_base text := private.handle_base(coalesce(nullif(new.raw_user_meta_data ->> 'handle', ''), v_name));
  v_handle text := v_base;
  v_tag text := '#' || nextval('private.user_tag_seq');
  n int := 1;
begin
  loop
    begin
      insert into public.profiles (id, username, handle, tag_code)
      values (new.id, v_name, v_handle, v_tag);
      return new;
    exception when unique_violation then
      -- handle sudah dipakai (termasuk oleh pendaftar bersamaan)
      n := n + 1;
      if n > 60 then
        raise;
      end if;
      -- setelah 50 percobaan berurutan, pakai angka acak
      v_handle := left(v_base, 17) || case when n <= 50 then n else 1000000 + floor(random() * 9000000)::int end;
    end;
  end loop;
end $$;

grant update (handle) on public.profiles to authenticated;

-- Kolom lama tetap; handle dan tag_code ditambahkan di belakang.
drop function public.list_reviews(int);
create function public.list_reviews(p_limit int default 500)
returns table (
  id uuid, name text, username text, avatar_url text,
  rating int, comment text, verified boolean, created_at timestamptz,
  level int, is_developer boolean, tag_code text, handle text
)
language sql stable security definer set search_path = '' as $$
  select r.id, coalesce(p.username, r.reviewer_name), p.username, p.avatar_url,
         r.rating, r.comment, p.id is not null, r.created_at,
         p.level, p.is_developer, p.tag_code, p.handle
  from public.app_reviews r
  left join public.profiles p on p.id = r.user_id and r.source = 'app'
  order by r.updated_at desc
  limit least(greatest(p_limit, 1), 500);
$$;
revoke execute on function public.list_reviews(int) from public, anon, authenticated;
grant execute on function public.list_reviews(int) to anon, authenticated, service_role;

drop function public.admin_search_users(text, int, boolean);
create function public.admin_search_users(p_query text default '', p_limit int default 20, p_banned_only boolean default false)
returns table (
  id uuid, username text, tag_code text, avatar_url text, exp int, level int,
  is_developer boolean, created_at timestamptz,
  is_banned boolean, banned_until timestamptz, ban_reason text, handle text
)
language plpgsql stable security definer set search_path = '' as $$
declare
  -- % dan _ dari pengguna dicari apa adanya
  v_like text := '%' || replace(replace(replace(ltrim(btrim(coalesce(p_query, '')), '@'),
                 '\', '\\'), '%', '\%'), '_', '\_') || '%';
begin
  perform private.require_developer();
  return query
    select p.id, p.username, p.tag_code, p.avatar_url, p.exp, p.level, p.is_developer, p.created_at,
           b.user_id is not null, b.banned_until, b.reason, p.handle
    from public.profiles p
    left join private.user_bans b
      on b.user_id = p.id and (b.banned_until is null or b.banned_until > now())
    where (p.username ilike v_like or p.handle ilike v_like or p.tag_code ilike v_like)
      and (not coalesce(p_banned_only, false) or b.user_id is not null)
    -- nomor yang persis sama paling atas
    order by p.tag_code = '#' || ltrim(btrim(coalesce(p_query, '')), '#') desc,
             b.updated_at desc nulls last, length(p.tag_code), p.tag_code
    limit least(greatest(coalesce(p_limit, 20), 1), 50);
end $$;
revoke execute on function public.admin_search_users(text, int, boolean) from public, anon, authenticated;
grant execute on function public.admin_search_users(text, int, boolean) to authenticated;

commit;
