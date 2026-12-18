-- Shared admin reporting cutoff; preserves all underlying business records.
-- Run in Supabase SQL Editor after schema-admin-access.sql has created is_admin().
-- Reporting starts at 9:00 PM Lagos time on December 17, 2026.

begin;

create table if not exists public.admin_reporting_settings (
  singleton boolean primary key default true check (singleton),
  started_at timestamptz not null default now()
);

alter table public.admin_reporting_settings enable row level security;
revoke all on public.admin_reporting_settings from anon, authenticated;

insert into public.admin_reporting_settings (singleton, started_at)
values (true, '2026-12-17 21:00:00+01'::timestamptz)
on conflict (singleton) do nothing;

create or replace function public.admin_reporting_baseline()
returns timestamptz
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_started_at timestamptz;
begin
  if public.is_admin() is distinct from true then
    raise exception 'ADMIN_REQUIRED';
  end if;

  select ars.started_at
    into v_started_at
    from public.admin_reporting_settings ars
   where ars.singleton = true;

  return v_started_at;
end;
$$;

create or replace function public.reset_admin_reporting_baseline()
returns timestamptz
language plpgsql
volatile
security definer
set search_path = ''
as $$
declare
  v_started_at timestamptz;
begin
  if public.is_admin() is distinct from true then
    raise exception 'ADMIN_REQUIRED';
  end if;

  update public.admin_reporting_settings
     set started_at = clock_timestamp()
   where singleton = true
  returning started_at into v_started_at;

  return v_started_at;
end;
$$;

revoke all on function public.admin_reporting_baseline() from public, anon;
revoke all on function public.reset_admin_reporting_baseline() from public, anon;
grant execute on function public.admin_reporting_baseline() to authenticated;
grant execute on function public.reset_admin_reporting_baseline() to authenticated;

commit;
