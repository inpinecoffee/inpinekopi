-- INPINE COFFEE: daily revenue / cashbook table
-- Jalankan sekali di Supabase SQL Editor setelah login Owner.
create table if not exists public.daily_revenues (
  id uuid primary key default gen_random_uuid(),
  business_date date not null unique,
  cash_amount numeric(14,2) not null default 0 check (cash_amount >= 0),
  online_amount numeric(14,2) not null default 0 check (online_amount >= 0),
  total_amount numeric(14,2) generated always as (cash_amount + online_amount) stored,
  cashier_cash numeric(14,2) not null default 0 check (cashier_cash >= 0),
  note text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

alter table public.daily_revenues enable row level security;
drop policy if exists "owner can manage daily revenues" on public.daily_revenues;
create policy "owner can manage daily revenues" on public.daily_revenues
  for all to authenticated
  using ((auth.jwt() ->> 'email') = 'GANTI_DENGAN_EMAIL_OWNER')
  with check ((auth.jwt() ->> 'email') = 'GANTI_DENGAN_EMAIL_OWNER');
grant select, insert, update, delete on public.daily_revenues to authenticated;
