-- Run once in Supabase: SQL Editor > New query > paste > Run
create table profiles(id uuid primary key references auth.users on delete cascade, name text not null, created_at timestamptz default now());
create table posts(id bigint generated always as identity primary key, user_id uuid not null default auth.uid() references profiles(id), body text, image_url text, created_at timestamptz default now());
create table likes(post_id bigint references posts on delete cascade, user_id uuid default auth.uid() references profiles(id), primary key(post_id,user_id));
create table comments(id bigint generated always as identity primary key, post_id bigint references posts on delete cascade, user_id uuid not null default auth.uid() references profiles(id), body text not null, created_at timestamptz default now());
create table stories(id bigint generated always as identity primary key, user_id uuid not null default auth.uid() references profiles(id), body text, image_url text, created_at timestamptz default now(), expires_at timestamptz default now()+interval '24 hours');
create table messages(id bigint generated always as identity primary key, sender_id uuid not null default auth.uid() references profiles(id), recipient_id uuid not null references profiles(id), body text not null, reply_to bigint references messages(id), read_at timestamptz, created_at timestamptz default now());
create table reactions(message_id bigint references messages on delete cascade, user_id uuid default auth.uid() references profiles(id), emoji text not null, primary key(message_id,user_id));
create index on messages(sender_id,recipient_id,created_at);
alter table profiles enable row level security; alter table posts enable row level security; alter table likes enable row level security; alter table comments enable row level security; alter table stories enable row level security; alter table messages enable row level security; alter table reactions enable row level security;
create policy "read profiles" on profiles for select to authenticated using(true);
create policy "own profile" on profiles for insert to authenticated with check(id=auth.uid());
create policy "update own profile" on profiles for update to authenticated using(id=auth.uid());
create policy "read posts" on posts for select to authenticated using(true);
create policy "write posts" on posts for insert to authenticated with check(user_id=auth.uid());
create policy "delete own posts" on posts for delete to authenticated using(user_id=auth.uid());
create policy "read likes" on likes for select to authenticated using(true);
create policy "write likes" on likes for insert to authenticated with check(user_id=auth.uid());
create policy "delete likes" on likes for delete to authenticated using(user_id=auth.uid());
create policy "read comments" on comments for select to authenticated using(true);
create policy "write comments" on comments for insert to authenticated with check(user_id=auth.uid());
create policy "read live stories" on stories for select to authenticated using(expires_at>now());
create policy "write stories" on stories for insert to authenticated with check(user_id=auth.uid());
create policy "read own chats" on messages for select to authenticated using(sender_id=auth.uid() or recipient_id=auth.uid());
create policy "send" on messages for insert to authenticated with check(sender_id=auth.uid());
create policy "mark read" on messages for update to authenticated using(recipient_id=auth.uid()) with check(recipient_id=auth.uid());
create policy "read reactions" on reactions for select to authenticated using(exists(select 1 from messages m where m.id=message_id and (m.sender_id=auth.uid() or m.recipient_id=auth.uid())));
create policy "react" on reactions for insert to authenticated with check(user_id=auth.uid());
create policy "change reaction" on reactions for update to authenticated using(user_id=auth.uid());
create policy "remove reaction" on reactions for delete to authenticated using(user_id=auth.uid());
-- Media bucket (public read, signed-in upload, 5 MB cap; app compresses images first)
insert into storage.buckets(id,name,public,file_size_limit) values('media','media',true,5242880);
create policy "upload media" on storage.objects for insert to authenticated with check(bucket_id='media');
-- Delete expired stories every hour (enable pg_cron in Database > Extensions first)
create extension if not exists pg_cron;
select cron.schedule('sanad-clean-stories','0 * * * *',$$delete from stories where expires_at<now()$$);
-- Realtime for chat
alter publication supabase_realtime add table messages, reactions;
