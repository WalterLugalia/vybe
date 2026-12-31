alter table public.videos
  add column caption text not null default '',
  add column published_at timestamptz,
  add constraint videos_caption_length check (char_length(caption) <= 300);

create or replace function public.enforce_video_status_transition()
returns trigger
language plpgsql
set search_path = public
as $$
begin
  if new.status is distinct from old.status then
    if not (
      (old.status = 'draft'
        and new.status in ('uploading', 'deleted'))
      or (old.status = 'uploading'
        and new.status in ('uploaded', 'processing', 'ready', 'failed', 'deleted'))
      or (old.status = 'uploaded'
        and new.status in ('processing', 'ready', 'failed', 'deleted'))
      or (old.status = 'processing'
        and new.status in ('ready', 'failed', 'deleted'))
      or (old.status = 'ready'
        and new.status in ('published', 'deleted'))
      or (old.status = 'published'
        and new.status in ('ready', 'deleted'))
      or (old.status = 'failed'
        and new.status in ('uploading', 'deleted'))
    ) then
      raise exception 'Invalid video status change: % -> %',
        old.status, new.status
        using errcode = '23514';
    end if;

    if new.status = 'published' then
      new.published_at := coalesce(new.published_at, now());
    end if;
  end if;

  new.updated_at = now();
  return new;
end;
$$;

create policy "Signed-in users read published videos"
  on public.videos for select
  to authenticated
  using (status = 'published');

create index videos_feed_idx
  on public.videos (published_at desc, id desc)
  where status = 'published';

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