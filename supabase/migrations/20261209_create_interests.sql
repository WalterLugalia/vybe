alter table public.profiles
  add column interests_completed_at timestamptz;

create table public.interests (
  id smallint generated always as identity primary key,
  slug text not null unique,
  name text not null,
  sort_order smallint not null
);

create table public.user_interests (
  user_id uuid not null references public.profiles (id) on delete cascade,
  interest_id smallint not null references public.interests (id) on delete cascade,
  primary key (user_id, interest_id)
);

alter table public.interests enable row level security;
alter table public.user_interests enable row level security;

create policy "Interests are readable by everyone"
  on public.interests for select
  to anon, authenticated
  using (true);

create policy "Users read their own interests"
  on public.user_interests for select
  to authenticated
  using ((select auth.uid()) = user_id);

create policy "Users add their own interests"
  on public.user_interests for insert
  to authenticated
  with check ((select auth.uid()) = user_id);

create policy "Users remove their own interests"
  on public.user_interests for delete
  to authenticated
  using ((select auth.uid()) = user_id);

insert into public.interests (slug, name, sort_order) values
  ('fashion', 'Fashion', 1),
  ('technology', 'Technology', 2),
  ('food', 'Food', 3),
  ('travel', 'Travel', 4),
  ('comedy', 'Comedy', 5),
  ('music', 'Music', 6),
  ('fitness', 'Fitness', 7),
  ('photography', 'Photography', 8)
on conflict (slug) do nothing;

create function public.set_my_interests(interest_ids smallint[])
returns void
language plpgsql
security invoker
set search_path = public
as $$
begin
  delete from public.user_interests
  where user_id = (select auth.uid());

  insert into public.user_interests (user_id, interest_id)
  select (select auth.uid()), i.id
  from public.interests i
  where i.id = any (interest_ids);

  update public.profiles
  set interests_completed_at = now()
  where id = (select auth.uid());
end;
$$;

revoke all on function public.set_my_interests(smallint[]) from public;
grant execute on function public.set_my_interests(smallint[]) to authenticated;