create table public.video_saves (
  user_id uuid not null references public.profiles (id) on delete cascade,
  video_id uuid not null references public.videos (id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (user_id, video_id)
);

create index video_saves_user_idx
  on public.video_saves (user_id, created_at desc);

alter table public.video_saves enable row level security;

create policy "Users read their own saves"
  on public.video_saves for select
  to authenticated
  using ((select auth.uid()) = user_id);

create policy "Users save published videos as themselves"
  on public.video_saves for insert
  to authenticated
  with check (
    (select auth.uid()) = user_id
    and exists (
      select 1 from public.videos v
      where v.id = video_id and v.status = 'published'
    )
  );

create policy "Users remove their own saves"
  on public.video_saves for delete
  to authenticated
  using ((select auth.uid()) = user_id);

create function public.set_video_save(p_video_id uuid, p_saved boolean)
returns boolean
language plpgsql
security invoker
set search_path = public
as $$
declare
  caller uuid := (select auth.uid());
begin
  if p_saved then
    insert into public.video_saves (user_id, video_id)
    values (caller, p_video_id)
    on conflict do nothing;
  else
    delete from public.video_saves
    where user_id = caller and video_id = p_video_id;
  end if;

  return exists (
    select 1 from public.video_saves
    where user_id = caller and video_id = p_video_id
  );
end;
$$;

revoke all on function public.set_video_save(uuid, boolean)
  from public, anon;
grant execute on function public.set_video_save(uuid, boolean)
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
  saved_by_me boolean,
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
    exists (
      select 1 from public.video_saves s
      where s.video_id = v.id and s.user_id = (select auth.uid())
    ) as saved_by_me,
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