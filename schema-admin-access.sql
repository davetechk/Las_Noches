-- Admin-only UI authorization for admin.html.
-- First create the admin account in Supabase Authentication > Users.
-- Replace ADMIN_EMAIL_HERE with that user's email, then run this script.

begin;

create table if not exists public.admin_users (
  user_id uuid primary key references auth.users(id) on delete cascade,
  created_at timestamptz not null default now()
);

alter table public.admin_users enable row level security;
revoke all on public.admin_users from anon, authenticated;

drop function if exists public.is_admin();
create function public.is_admin()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from public.admin_users au
    where au.user_id = auth.uid()
  );
$$;

revoke all on function public.is_admin() from public, anon;
grant execute on function public.is_admin() to authenticated;

insert into public.admin_users (user_id)
select id
from auth.users
where lower(email) = lower('ADMIN_EMAIL_HERE')
on conflict (user_id) do nothing;

commit;

-- Verify the allowlist entry exists (returns the admin's user ID only):
-- select user_id from public.admin_users;
