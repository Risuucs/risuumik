-- 0003: komentar chapter, global chat, Realtime
create table public.chapter_comments (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  comic_key text not null check (length(comic_key) between 1 and 300),
  chapter_number numeric,
  content text not null check (length(btrim(content)) between 1 and 1000),
  created_at timestamptz not null default now()
);
create index chapter_comments_lookup on public.chapter_comments (comic_key, chapter_number, created_at desc);
create index chapter_comments_user on public.chapter_comments (user_id);

create table public.global_messages (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  content text not null check (length(btrim(content)) between 1 and 500),
  created_at timestamptz not null default now()
);
create index global_messages_terbaru on public.global_messages (created_at desc);
create index global_messages_user on public.global_messages (user_id);

alter table public.chapter_comments enable row level security;
alter table public.global_messages enable row level security;
revoke all on public.chapter_comments, public.global_messages from anon, authenticated;

grant select on public.chapter_comments to anon, authenticated;
grant select on public.global_messages to authenticated;
-- id dan created_at sengaja tidak bisa diisi client
grant insert (user_id, comic_key, chapter_number, content) on public.chapter_comments to authenticated;
grant insert (user_id, content) on public.global_messages to authenticated;
grant delete on public.chapter_comments, public.global_messages to authenticated;
grant select, insert, update, delete on public.chapter_comments, public.global_messages to service_role;

create policy komentar_baca on public.chapter_comments
  for select to anon, authenticated using (true);
create policy komentar_tulis on public.chapter_comments
  for insert to authenticated with check ((select auth.uid()) = user_id);
create policy komentar_hapus on public.chapter_comments
  for delete to authenticated using ((select auth.uid()) = user_id);

create policy chat_baca on public.global_messages
  for select to authenticated using (true);
create policy chat_tulis on public.global_messages
  for insert to authenticated with check ((select auth.uid()) = user_id);
create policy chat_hapus on public.global_messages
  for delete to authenticated using ((select auth.uid()) = user_id);

alter publication supabase_realtime add table public.global_messages, public.chapter_comments;
