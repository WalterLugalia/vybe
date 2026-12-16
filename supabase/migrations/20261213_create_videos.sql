create table public.videos (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles (id) on delete cascade,
  status text not null default 'draft',
  mux_asset_id text unique,
  mux_playback_id text,
  duration_seconds numeric,
  aspect_ratio text,
  error_message text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint videos_status_valid check (
    status in (
      'draft', 'uploading', 'uploaded', 'processing',
      'ready', 'failed', 'published', 'deleted'
    )
  )
);

create index videos_user_created_idx
  on public.videos (user_id, created_at desc);
create index videos_status_idx
  on public.videos (status);

create table public.video_upload_sessions (
  id uuid primary key default gen_random_uuid(),
  video_id uuid not null references public.videos (id) on delete cascade,
  user_id uuid not null references public.profiles (id) on delete cascade,
  mux_upload_id text unique,
  status text not null default 'created',
  expires_at timestamptz not null,
  created_at timestamptz not null default now(),
  constraint video_upload_sessions_status_valid check (
    status in (
      'created', 'uploading', 'completed',
      'failed', 'cancelled', 'expired'
    )
  )
);

create index video_upload_sessions_video_idx
  on public.video_upload_sessions (video_id);
create index video_upload_sessions_user_idx
  on public.video_upload_sessions (user_id);

alter table public.videos enable row level security;
alter table public.video_upload_sessions enable row level security;

create policy "Users read their own videos"
  on public.videos for select
  to authenticated
  using ((select auth.uid()) = user_id);

create policy "Users read their own upload sessions"
  on public.video_upload_sessions for select
  to authenticated
  using ((select auth.uid()) = user_id);

create function public.enforce_video_status_transition()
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
  end if;

  new.updated_at = now();
  return new;
end;
$$;

create trigger videos_status_transition
  before update on public.videos
  for each row execute function public.enforce_video_status_transition();