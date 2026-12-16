-- Add Couch (seat 16) as a shared location.
-- Run once in Supabase SQL Editor; safe to rerun.

begin;

do $$
declare
  check_row record;
begin
  for check_row in
    select conname
    from pg_constraint
    where conrelid = 'public.seats'::regclass
      and contype = 'c'
      and pg_get_constraintdef(oid) ilike '%seat_number%'
  loop
    execute format('alter table public.seats drop constraint %I', check_row.conname);
  end loop;
end;
$$;

alter table public.seats
  add constraint seats_seat_number_check check (seat_number between 1 and 16);

insert into public.seats (seat_number, is_active)
values (16, true)
on conflict (seat_number) do update set is_active = true;

create or replace function public.claim_voucher_and_log_entry(
  p_session_id   uuid,
  p_entry_date   date,
  p_voucher_code text,
  p_seat_number  int,
  p_time_in      time,
  p_duration_hrs numeric,
  p_amount_paid  numeric
)
returns public.entries
language plpgsql
security definer
set search_path = public
as $$
declare
  v_entry   public.entries;
  v_claimed int;
begin
  insert into public.vouchers (code, duration_hrs, omada_status)
  values (p_voucher_code, p_duration_hrs, 'manual')
  on conflict (code) do nothing;

  update public.vouchers
     set status = 'in_use', claimed_at = now()
   where code = p_voucher_code
     and status = 'unused';

  get diagnostics v_claimed = row_count;
  if v_claimed = 0 then
    raise exception 'VOUCHER_UNAVAILABLE'
      using hint = 'That voucher has already been used.';
  end if;

  -- Regular seats are exclusive; Couch (16) is intentionally shared.
  if p_seat_number is not null
     and p_seat_number <> 16
     and exists (
       select 1 from public.entries
        where seat_number = p_seat_number
          and time_out is null
          and expires_at > now()
     ) then
    raise exception 'SEAT_OCCUPIED'
      using hint = 'That seat is still occupied.';
  end if;

  insert into public.entries (
    session_id, entry_date, voucher_code, seat_number,
    time_in, duration_hrs, amount_paid
  ) values (
    p_session_id, p_entry_date, p_voucher_code, p_seat_number,
    p_time_in, p_duration_hrs, p_amount_paid
  )
  returning * into v_entry;

  return v_entry;
end;
$$;

grant execute on function public.claim_voucher_and_log_entry(uuid, date, text, integer, time, numeric, numeric)
  to authenticated;

commit;