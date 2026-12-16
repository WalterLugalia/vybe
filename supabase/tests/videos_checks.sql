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