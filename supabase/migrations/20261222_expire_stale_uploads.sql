create function public.expire_stale_uploads()
returns integer
language plpgsql
set search_path = public
as $$
declare
  affected integer;
begin
  with expired as (
    update public.video_upload_sessions
    set status = 'expired'
    where status in ('created', 'uploading')
      and expires_at < now() - interval '10 minutes'
    returning video_id
  )
  update public.videos
  set status = 'failed',
      error_message = 'The upload expired before it finished.'
  where id in (select video_id from expired)
    and status = 'uploading';

  get diagnostics affected = row_count;
  return affected;
end;
$$;

revoke all on function public.expire_stale_uploads()
  from public, anon, authenticated;

select cron.schedule(
  'expire-stale-uploads',
  '*/15 * * * *',
  $$select public.expire_stale_uploads()$$
);