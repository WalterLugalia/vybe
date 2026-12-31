alter table public.videos
  add column like_count integer not null default 0,
  add constraint videos_like_count_not_negative check (like_count >= 0);

create table public.video_likes (
  user_id uuid not null references public.profiles (id) on delete cascade,
  video_id uuid not null references public.videos (id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (user_id, video_id)
);

create index video_likes_video_idx on public.video_likes (video_id);

alter table public.video_likes enable row level security;

create policy "Users read their own likes"
  on public.video_likes for select
  to authenticated
  using ((select auth.uid()) = user_id);

create policy "Users like published videos as themselves"
  on public.video_likes for insert
  to authenticated
  with check (
    (select auth.uid()) = user_id
    and exists (
      select 1 from public.videos v
      where v.id = video_id and v.status = 'published'
    )
  );

create policy "Users remove their own likes"
  on public.video_likes for delete
  to authenticated
  using ((select auth.uid()) = user_id);

create function public.sync_video_like_count()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  if tg_op = 'INSERT' then
    update public.videos
    set like_count = like_count + 1
    where id = new.video_id;
  elsif tg_op = 'DELETE' then
    update public.videos
    set like_count = greatest(like_count - 1, 0)
    where id = old.video_id;
  end if;
  return null;
end;
$$;

revoke all on function public.sync_video_like_count()
  from public, anon, authenticated;

create trigger video_likes_count
  after insert or delete on public.video_likes
  for each row execute function public.sync_video_like_count();

create function public.set_video_like(p_video_id uuid, p_liked boolean)
returns integer
language plpgsql
security invoker
set search_path = public
as $$
declare
  caller uuid := (select auth.uid());
  new_count integer;
begin
  if p_liked then
    insert into public.video_likes (user_id, video_id)
    values (caller, p_video_id)
    on conflict do nothing;
  else
    delete from public.video_likes
    where user_id = caller and video_id = p_video_id;
  end if;

  select like_count into new_count
  from public.videos
  where id = p_video_id;

  return coalesce(new_count, 0);
end;
$$;

revoke all on function public.set_video_like(uuid, boolean)
  from public, anon;
grant execute on function public.set_video_like(uuid, boolean)
  to authenticated;

drop function public.get_discover_feed(integer, timestamptz, uuid);

create function public.get_discover_feed(
  page_size integer default 10,
  cursor_published_at timestamptz default null,
  cursor_id uuid default null
)
returns table (
  id uuid,
  user_id uuid,
  caption text,
  mux_playback_id text,
  duration_seconds numeric,
  aspect_ratio text,
  published_at timestamptz,
  like_count integer,
  liked_by_me boolean,
  username text,
  display_name text,
  avatar_url text
)
language sql
stable
security invoker
set search_path = public
as $$
  select
    v.id,
    v.user_id,
    v.caption,
    v.mux_playback_id,
    v.duration_seconds,
    v.aspect_ratio,
    v.published_at,
    v.like_count,
    exists (
      select 1 from public.video_likes l
      where l.video_id = v.id and l.user_id = (select auth.uid())
    ) as liked_by_me,
    p.username,
    p.display_name,
    p.avatar_url
  from public.videos v
  join public.profiles p on p.id = v.user_id
  where v.status = 'published'
    and v.mux_playback_id is not null
    and (
      cursor_published_at is null
      or (v.published_at, v.id) < (cursor_published_at, cursor_id)
    )
  order by v.published_at desc, v.id desc
  limit least(greatest(page_size, 1), 30);
$$;

revoke all on function public.get_discover_feed(integer, timestamptz, uuid)
  from public, anon;
grant execute on function public.get_discover_feed(integer, timestamptz, uuid)
  to authenticated;