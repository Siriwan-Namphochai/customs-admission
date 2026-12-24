alter table public.profiles
  add column if not exists full_name text,
  add column if not exists email text;

create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.profiles (id, full_name, email, role, status)
  values (
    new.id,
    new.raw_user_meta_data ->> 'full_name',
    new.email,
    'member',
    'pending'
  )
  on conflict (id) do nothing;

  return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;

create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

insert into public.profiles (id, full_name, email, role, status)
select
  id,
  raw_user_meta_data ->> 'full_name',
  email,
  'member',
  'pending'
from auth.users
on conflict (id) do update
set
  full_name = coalesce(profiles.full_name, excluded.full_name),
  email = coalesce(profiles.email, excluded.email);
