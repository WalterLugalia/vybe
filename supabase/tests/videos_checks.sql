-- Manual checks for the videos table rules.
-- Run each block on its own in the Supabase SQL Editor.
-- Replace USER_A_ID with the id of a row in the profiles table.
-- Every block ends with rollback, so nothing is saved.

-- Check A: a normal life is allowed. Expected result: published
begin;

insert into public.videos (id, user_id)
values ('11111111-1111-1111-1111-111111111111', 'USER_A_ID');

update public.videos set status = 'uploading'
  where id = '11111111-1111-1111-1111-111111111111';
update public.videos set status = 'processing'
  where id = '11111111-1111-1111-1111-111111111111';
update public.videos set status = 'ready'
  where id = '11111111-1111-1111-1111-111111111111';
update public.videos set status = 'published'
  where id = '11111111-1111-1111-1111-111111111111';

select status from public.videos
  where id = '11111111-1111-1111-1111-111111111111';

rollback;

-- Check B: a wrong jump is refused.
-- Expected: error "Invalid video status change: draft -> published"
begin;

insert into public.videos (id, user_id)
values ('22222222-2222-2222-2222-222222222222', 'USER_A_ID');

update public.videos set status = 'published'
  where id = '22222222-2222-2222-2222-222222222222';

rollback;

-- Check C1: the owner sees their own video. Expected: owner_sees = 1
begin;

insert into public.videos (id, user_id)
values ('33333333-3333-3333-3333-333333333333', 'USER_A_ID');

select set_config(
  'request.jwt.claims',
  json_build_object('sub', 'USER_A_ID', 'role', 'authenticated')::text,
  true
);
set local role authenticated;

select count(*) as owner_sees from public.videos;

rollback;

-- Check C2: a stranger sees nothing. Expected: stranger_sees = 0
begin;

insert into public.videos (id, user_id)
values ('33333333-3333-3333-3333-333333333333', 'USER_A_ID');

select set_config(
  'request.jwt.claims',
  json_build_object('sub', gen_random_uuid(), 'role', 'authenticated')::text,
  true
);
set local role authenticated;

select count(*) as stranger_sees from public.videos;

rollback;

-- Check D: the app cannot write directly.
-- Expected: error "new row violates row-level security policy"
begin;

select set_config(
  'request.jwt.claims',
  json_build_object('sub', 'USER_A_ID', 'role', 'authenticated')::text,
  true
);
set local role authenticated;

insert into public.videos (user_id) values ('USER_A_ID');

rollback;

begin;

insert into public.videos
  (id, user_id, status, mux_playback_id, caption, published_at)
values
  ('aaaaaaaa-0000-0000-0000-000000000001', 'USER_A_ID', 'published',
   'testplay1', 'first', now() - interval '3 minutes'),
  ('aaaaaaaa-0000-0000-0000-000000000002', 'USER_A_ID', 'published',
   'testplay2', 'second', now() - interval '2 minutes'),
  ('aaaaaaaa-0000-0000-0000-000000000003', 'USER_A_ID', 'published',
   'testplay3', 'third', now() - interval '1 minute'),
  ('aaaaaaaa-0000-0000-0000-000000000004', 'USER_A_ID', 'ready',
   'testplay4', 'not published', null);

select set_config(
  'request.jwt.claims',
  json_build_object('sub', gen_random_uuid()::text, 'role', 'authenticated')::text,
  true
);
set local role authenticated;

select caption from public.get_discover_feed(10);

rollback;

select 'page 1' as page, caption from public.get_discover_feed(2)
union all
select 'page 2', caption from public.get_discover_feed(
  2,
  (select published_at from public.videos
    where id = 'aaaaaaaa-0000-0000-0000-000000000002'),
  'aaaaaaaa-0000-0000-0000-000000000002'
);


select count(*) as stranger_sees
from public.videos
where id::text like 'aaaaaaaa-%';

begin;
set local role anon;
select * from public.get_discover_feed(1);
rollback;

begin;

insert into public.videos (id, user_id)
values ('bbbbbbbb-0000-0000-0000-000000000001', 'USER_A_ID');
update public.videos set status = 'uploading'
  where id = 'bbbbbbbb-0000-0000-0000-000000000001';
update public.videos set status = 'ready'
  where id = 'bbbbbbbb-0000-0000-0000-000000000001';
update public.videos set status = 'published'
  where id = 'bbbbbbbb-0000-0000-0000-000000000001';

select status, published_at is not null as has_publish_time
from public.videos
where id = 'bbbbbbbb-0000-0000-0000-000000000001';

rollback;


begin;

insert into public.videos
  (id, user_id, status, mux_playback_id, caption, published_at)
values
  ('cccccccc-0000-0000-0000-000000000001', 'USER_A_ID', 'published',
   'likeplay1', 'like test', now());

select set_config(
  'request.jwt.claims',
  json_build_object('sub', 'USER_A_ID', 'role', 'authenticated')::text,
  true
);
set local role authenticated;

select public.set_video_like('cccccccc-0000-0000-0000-000000000001', true)
  as after_like;
select public.set_video_like('cccccccc-0000-0000-0000-000000000001', true)
  as after_repeat;
select public.set_video_like('cccccccc-0000-0000-0000-000000000001', false)
  as after_unlike;
select public.set_video_like('cccccccc-0000-0000-0000-000000000001', false)
  as after_second_unlike;

rollback;


select public.set_video_like('cccccccc-0000-0000-0000-000000000001', true);

select set_config(
  'request.jwt.claims',
  json_build_object('sub', gen_random_uuid()::text, 'role', 'authenticated')::text,
  true
);

select like_count as stranger_sees_count
from public.videos
where id = 'cccccccc-0000-0000-0000-000000000001';

select count(*) as stranger_sees_likes from public.video_likes;



select caption, like_count, liked_by_me
from public.get_discover_feed(10)
where id = 'cccccccc-0000-0000-0000-000000000001';

begin;

insert into public.videos
  (id, user_id, status, mux_playback_id, caption, published_at)
values
  ('dddddddd-0000-0000-0000-000000000001',
   'a2663f39-bf43-42d5-a024-96249181cf94', 'published',
   'saveplay1', 'save test', now());

select set_config(
  'request.jwt.claims',
  json_build_object(
    'sub', 'a2663f39-bf43-42d5-a024-96249181cf94',
    'role', 'authenticated')::text,
  true
);
set local role authenticated;

select
  public.set_video_save(v.id, true) as after_save,
  public.set_video_save(v.id, true) as after_repeat,
  public.set_video_save(v.id, false) as after_unsave,
  public.set_video_save(v.id, false) as after_second_unsave
from (select 'dddddddd-0000-0000-0000-000000000001'::uuid as id) v;

rollback;


begin;

insert into public.videos
  (id, user_id, status, mux_playback_id, caption, published_at)
values
  ('dddddddd-0000-0000-0000-000000000001',
   'a2663f39-bf43-42d5-a024-96249181cf94', 'published',
   'saveplay1', 'save test', now());

select set_config(
  'request.jwt.claims',
  json_build_object(
    'sub', 'a2663f39-bf43-42d5-a024-96249181cf94',
    'role', 'authenticated')::text,
  true
);
set local role authenticated;

select public.set_video_save('dddddddd-0000-0000-0000-000000000001', true);

create temporary table owner_result as
  select count(*) as owner_sees from public.video_saves;
grant select on owner_result to authenticated;

select set_config(
  'request.jwt.claims',
  json_build_object('sub', gen_random_uuid()::text, 'role', 'authenticated')::text,
  true
);

select
  (select owner_sees from owner_result) as owner_sees,
  (select count(*) from public.video_saves) as stranger_sees;

rollback;


begin;

insert into public.videos
  (id, user_id, status, mux_playback_id, caption, published_at)
values
  ('dddddddd-0000-0000-0000-000000000001',
   'a2663f39-bf43-42d5-a024-96249181cf94', 'published',
   'saveplay1', 'save test', now());

select set_config(
  'request.jwt.claims',
  json_build_object(
    'sub', 'a2663f39-bf43-42d5-a024-96249181cf94',
    'role', 'authenticated')::text,
  true
);
set local role authenticated;

select public.set_video_save('dddddddd-0000-0000-0000-000000000001', true);

select caption, liked_by_me, saved_by_me
from public.get_discover_feed(10)
where id = 'dddddddd-0000-0000-0000-000000000001';

rollback;



begin;

insert into public.videos
  (id, user_id, status, mux_playback_id, caption, published_at)
values
  ('dddddddd-0000-0000-0000-000000000001',
   'a2663f39-bf43-42d5-a024-96249181cf94', 'published',
   'saveplay1', 'save test', now());

select set_config(
  'request.jwt.claims',
  json_build_object(
    'sub', 'a2663f39-bf43-42d5-a024-96249181cf94',
    'role', 'authenticated')::text,
  true
);
set local role authenticated;

select public.set_video_save('dddddddd-0000-0000-0000-000000000001', true);

select set_config(
  'request.jwt.claims',
  json_build_object('sub', gen_random_uuid()::text, 'role', 'authenticated')::text,
  true
);

select caption, saved_by_me
from public.get_discover_feed(10)
where id = 'dddddddd-0000-0000-0000-000000000001';

rollback;



begin;

insert into public.videos
  (id, user_id, status, mux_playback_id, caption)
values
  ('dddddddd-0000-0000-0000-000000000002',
   'a2663f39-bf43-42d5-a024-96249181cf94', 'ready',
   'saveplay2', 'not published');

select set_config(
  'request.jwt.claims',
  json_build_object(
    'sub', 'a2663f39-bf43-42d5-a024-96249181cf94',
    'role', 'authenticated')::text,
  true
);
set local role authenticated;

select public.set_video_save('dddddddd-0000-0000-0000-000000000002', true);

rollback;


begin;
set local role anon;
select public.set_video_save('dddddddd-0000-0000-0000-000000000001', true);
rollback;