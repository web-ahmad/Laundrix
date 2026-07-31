-- ============================================================================
-- LaundryPro AI — Phase 5: Workforce & Payroll
-- ============================================================================
-- 0003_inventory_finance.sql ke baad chalayein. Idempotent hai.
--
--   1. Employment types (salary / piece rate) users pe
--   2. Piece rates (Shirt Iron = 20, Suit Iron = 80 ...)
--   3. Attendance + leaves + overtime
--   4. Work assignments (andar ke workers aur bahar ke vendors dono)
--   5. Outsourced vendor work slips
--   6. Salary advances + payslips
--   7. Performance aur payroll views
--   8. RLS
-- ============================================================================


-- ────────────────────────────────────────────────────────────────────────────
-- 1. EMPLOYMENT TYPE
-- ────────────────────────────────────────────────────────────────────────────
alter table public.users
  add column if not exists employment_type   text not null default 'salary'
                             check (employment_type in ('salary', 'piece_rate', 'contract')),
  add column if not exists monthly_salary    numeric(12,2) not null default 0,
  add column if not exists joining_date      date,
  add column if not exists cnic              text,
  add column if not exists emergency_contact text,
  add column if not exists bank_account      text;


-- ────────────────────────────────────────────────────────────────────────────
-- 2. PIECE RATES
-- ────────────────────────────────────────────────────────────────────────────
-- employee_id null = poore business ka default rate.
-- Kisi khaas worker ka alag rate ho to us ki apni row bana dein.
create table if not exists public.piece_rates (
  id            uuid primary key default gen_random_uuid(),
  business_id   uuid not null references public.businesses(id) on delete cascade,
  employee_id   uuid references public.users(id) on delete cascade,
  garment_category text not null,          -- Shirt, Pant, Suit, Coat, Blanket
  work_type     text not null default 'iron',
                  -- iron, wash, fold, pack, stitch
  rate          numeric(10,2) not null default 0,
  is_active     boolean not null default true,
  created_at    timestamptz not null default now()
);

create unique index if not exists piece_rates_uniq
  on public.piece_rates (
    business_id,
    coalesce(employee_id, '00000000-0000-0000-0000-000000000000'::uuid),
    garment_category,
    work_type
  );


-- ────────────────────────────────────────────────────────────────────────────
-- 3. ATTENDANCE
-- ────────────────────────────────────────────────────────────────────────────
create table if not exists public.attendance (
  id              uuid primary key default gen_random_uuid(),
  business_id     uuid not null references public.businesses(id) on delete cascade,
  branch_id       uuid references public.branches(id) on delete set null,
  employee_id     uuid not null references public.users(id) on delete cascade,
  date            date not null default current_date,
  status          text not null default 'present'
                    check (status in ('present', 'absent', 'leave', 'half_day', 'holiday')),
  check_in        timestamptz,
  check_out       timestamptz,
  overtime_hours  numeric(6,2) not null default 0,
  note            text,
  marked_by       uuid references public.users(id) on delete set null,
  created_at      timestamptz not null default now()
);

-- Ek din ki ek hi hazri.
create unique index if not exists attendance_employee_date_uniq
  on public.attendance (employee_id, date);

create index if not exists attendance_business_date_idx
  on public.attendance (business_id, date desc);


create table if not exists public.leave_requests (
  id           uuid primary key default gen_random_uuid(),
  business_id  uuid not null references public.businesses(id) on delete cascade,
  employee_id  uuid not null references public.users(id) on delete cascade,
  from_date    date not null,
  to_date      date not null,
  leave_type   text not null default 'casual'
                 check (leave_type in ('casual', 'sick', 'annual', 'unpaid', 'emergency')),
  reason       text,
  status       text not null default 'pending'
                 check (status in ('pending', 'approved', 'rejected')),
  reviewed_by  uuid references public.users(id) on delete set null,
  reviewed_at  timestamptz,
  created_at   timestamptz not null default now()
);


-- ────────────────────────────────────────────────────────────────────────────
-- 4. OUTSOURCED VENDORS
-- ────────────────────────────────────────────────────────────────────────────
-- Bahar ke washer/dhobi. suppliers table hi use karte hain taake vendor dues
-- ka hisab ek hi jagah rahe — bas qism alag kar dete hain.
alter table public.suppliers
  add column if not exists supplier_type text not null default 'material'
                             check (supplier_type in ('material', 'service'));

-- Vendor ka rate list (50 shirts x Rs.35 wagera).
create table if not exists public.vendor_rates (
  id               uuid primary key default gen_random_uuid(),
  business_id      uuid not null references public.businesses(id) on delete cascade,
  supplier_id      uuid not null references public.suppliers(id) on delete cascade,
  garment_category text not null,
  work_type        text not null default 'wash',
  rate             numeric(10,2) not null default 0,
  is_active        boolean not null default true,
  created_at       timestamptz not null default now()
);

create unique index if not exists vendor_rates_uniq
  on public.vendor_rates (supplier_id, garment_category, work_type);


-- Vendor ko maal bhejne ki parchi.
create table if not exists public.vendor_work_slips (
  id            uuid primary key default gen_random_uuid(),
  business_id   uuid not null references public.businesses(id) on delete cascade,
  branch_id     uuid references public.branches(id) on delete set null,
  supplier_id   uuid not null references public.suppliers(id) on delete cascade,
  slip_number   text,
  status        text not null default 'sent'
                  check (status in ('sent', 'partial', 'returned', 'cancelled')),
  sent_at       timestamptz not null default now(),
  expected_return timestamptz,
  returned_at   timestamptz,
  total_amount  numeric(12,2) not null default 0,
  notes         text,
  created_by    uuid references public.users(id) on delete set null,
  created_at    timestamptz not null default now(),
  updated_at    timestamptz not null default now()
);

create sequence if not exists public.slip_number_seq start with 1;

create or replace function public.set_slip_number()
returns trigger
language plpgsql
as $$
begin
  if new.slip_number is null or new.slip_number = '' then
    new.slip_number := 'WS-' || lpad(nextval('public.slip_number_seq')::text, 5, '0');
  end if;
  return new;
end;
$$;

drop trigger if exists vendor_work_slips_set_number on public.vendor_work_slips;
create trigger vendor_work_slips_set_number
  before insert on public.vendor_work_slips
  for each row execute function public.set_slip_number();

drop trigger if exists vendor_work_slips_touch on public.vendor_work_slips;
create trigger vendor_work_slips_touch before update on public.vendor_work_slips
  for each row execute function public.touch_updated_at();


create table if not exists public.vendor_work_slip_items (
  id               uuid primary key default gen_random_uuid(),
  slip_id          uuid not null references public.vendor_work_slips(id) on delete cascade,
  order_id         uuid references public.orders(id) on delete set null,
  garment_category text not null,
  work_type        text not null default 'wash',
  quantity         numeric(10,2) not null default 1,
  rate             numeric(10,2) not null default 0,
  total            numeric(12,2) not null default 0,
  returned_quantity numeric(10,2) not null default 0,
  created_at       timestamptz not null default now()
);

create index if not exists vendor_work_slip_items_slip_idx
  on public.vendor_work_slip_items (slip_id);


-- ────────────────────────────────────────────────────────────────────────────
-- 5. WORK ASSIGNMENTS
-- ────────────────────────────────────────────────────────────────────────────
-- Kis ne, kis ko, kya kaam diya. Piece-rate ki kamai isi se banti hai.
create table if not exists public.work_assignments (
  id               uuid primary key default gen_random_uuid(),
  business_id      uuid not null references public.businesses(id) on delete cascade,
  branch_id        uuid references public.branches(id) on delete set null,
  order_id         uuid references public.orders(id) on delete set null,

  -- Ya to andar ka worker, ya bahar ka vendor — dono nahi.
  employee_id      uuid references public.users(id) on delete set null,
  supplier_id      uuid references public.suppliers(id) on delete set null,

  assigned_by      uuid references public.users(id) on delete set null,
  garment_category text not null,
  work_type        text not null default 'iron',
  quantity         numeric(10,2) not null default 1,

  -- Rate assignment ke waqt ka snapshot hai. Baad mein rate badalne se
  -- purani kamai nahi badalni chahiye.
  rate             numeric(10,2) not null default 0,
  earning          numeric(12,2) not null default 0,

  status           text not null default 'assigned'
                     check (status in ('assigned', 'in_progress', 'completed', 'rejected', 'cancelled')),
  expected_completion timestamptz,
  started_at       timestamptz,
  completed_at     timestamptz,

  -- Quality tracking
  rejected_quantity numeric(10,2) not null default 0,
  damage_reported   boolean not null default false,
  remarks           text,

  created_at       timestamptz not null default now(),
  updated_at       timestamptz not null default now(),

  constraint work_assignment_has_worker
    check (employee_id is not null or supplier_id is not null)
);

create index if not exists work_assignments_employee_idx
  on public.work_assignments (employee_id, completed_at desc);
create index if not exists work_assignments_business_idx
  on public.work_assignments (business_id, status);
create index if not exists work_assignments_order_idx
  on public.work_assignments (order_id);

drop trigger if exists work_assignments_touch on public.work_assignments;
create trigger work_assignments_touch before update on public.work_assignments
  for each row execute function public.touch_updated_at();


-- Kamai hamesha (quantity − rejected) × rate hoti hai. Client pe bharosa
-- karne ke bajaye DB khud nikalta hai.
create or replace function public.calc_assignment_earning()
returns trigger
language plpgsql
as $$
begin
  new.earning := greatest(new.quantity - new.rejected_quantity, 0) * new.rate;
  return new;
end;
$$;

drop trigger if exists work_assignments_earning on public.work_assignments;
create trigger work_assignments_earning
  before insert or update on public.work_assignments
  for each row execute function public.calc_assignment_earning();


-- ────────────────────────────────────────────────────────────────────────────
-- 6. ADVANCES & PAYSLIPS
-- ────────────────────────────────────────────────────────────────────────────
create table if not exists public.salary_advances (
  id           uuid primary key default gen_random_uuid(),
  business_id  uuid not null references public.businesses(id) on delete cascade,
  employee_id  uuid not null references public.users(id) on delete cascade,
  amount       numeric(12,2) not null,
  note         text,
  given_at     timestamptz not null default now(),
  -- Jab kisi payslip mein kaat liya jaye to yahan us ki id aa jati hai.
  settled_in   uuid,
  created_by   uuid references public.users(id) on delete set null,
  created_at   timestamptz not null default now()
);

create index if not exists salary_advances_employee_idx
  on public.salary_advances (employee_id, settled_in);


create table if not exists public.payslips (
  id                  uuid primary key default gen_random_uuid(),
  business_id         uuid not null references public.businesses(id) on delete cascade,
  branch_id           uuid references public.branches(id) on delete set null,
  employee_id         uuid not null references public.users(id) on delete cascade,

  period_start        date not null,
  period_end          date not null,

  base_salary         numeric(12,2) not null default 0,
  piece_earnings      numeric(12,2) not null default 0,
  overtime_amount     numeric(12,2) not null default 0,
  bonus               numeric(12,2) not null default 0,
  deductions          numeric(12,2) not null default 0,
  advance_deducted    numeric(12,2) not null default 0,
  net_payable         numeric(12,2) not null default 0,

  present_days        integer not null default 0,
  absent_days         integer not null default 0,
  leave_days          integer not null default 0,
  overtime_hours      numeric(6,2) not null default 0,
  garments_completed  numeric(12,2) not null default 0,

  status              text not null default 'draft'
                        check (status in ('draft', 'approved', 'paid')),
  paid_at             timestamptz,
  payment_method      text,
  notes               text,
  created_by          uuid references public.users(id) on delete set null,
  created_at          timestamptz not null default now(),
  updated_at          timestamptz not null default now()
);

create unique index if not exists payslips_employee_period_uniq
  on public.payslips (employee_id, period_start, period_end);

drop trigger if exists payslips_touch on public.payslips;
create trigger payslips_touch before update on public.payslips
  for each row execute function public.touch_updated_at();


-- Payslip 'paid' hote hi expense ban jaye, warna P&L mein salary nazar hi nahi aati.
create or replace function public.payslip_to_expense()
returns trigger
language plpgsql
security definer set search_path = public
as $$
declare
  emp_name text;
begin
  if new.status = 'paid' and (old.status is distinct from 'paid') then
    select name into emp_name from public.users where id = new.employee_id;

    insert into public.expenses
      (business_id, branch_id, title, category, amount, expense_date, payment_method, created_by)
    values
      (new.business_id, new.branch_id,
       'Salary — ' || coalesce(emp_name, 'Employee'),
       'Salary', new.net_payable,
       coalesce(new.paid_at, now()),
       coalesce(new.payment_method, 'Cash'),
       new.created_by);

    -- Jo advance kaata gaya wo settle mark ho jaye.
    update public.salary_advances
    set settled_in = new.id
    where employee_id = new.employee_id and settled_in is null;
  end if;

  return new;
end;
$$;

drop trigger if exists payslips_expense on public.payslips;
create trigger payslips_expense
  after update on public.payslips
  for each row execute function public.payslip_to_expense();


-- ────────────────────────────────────────────────────────────────────────────
-- 7. PAYROLL CALCULATION
-- ────────────────────────────────────────────────────────────────────────────
-- Ek employee ka ek arse ka hisab. Payslip banane se pehle preview ke liye
-- bhi yahi function chalta hai, taake dono jagah number ek hi rahen.
create or replace function public.calculate_payroll(
  p_employee_id uuid,
  p_from date,
  p_to   date
)
returns table (
  base_salary        numeric,
  piece_earnings     numeric,
  overtime_hours     numeric,
  overtime_amount    numeric,
  present_days       integer,
  absent_days        integer,
  leave_days         integer,
  half_days          integer,
  garments_completed numeric,
  advance_outstanding numeric,
  absent_deduction   numeric
)
language plpgsql
stable security definer set search_path = public
as $$
declare
  emp              public.users%rowtype;
  working_days     integer;
  per_day          numeric;
  hourly           numeric;
begin
  select * into emp from public.users where id = p_employee_id;
  if not found then
    return;
  end if;

  -- Arse ke kul din (attendance calendar ke liye).
  working_days := greatest((p_to - p_from) + 1, 1);
  per_day := case when emp.employment_type = 'salary'
                  then emp.monthly_salary / working_days else 0 end;
  -- Overtime = ek din ki tankhwah / 8 ghante, dedh guna.
  hourly := case when per_day > 0 then (per_day / 8) * 1.5 else 0 end;

  select
    coalesce(count(*) filter (where a.status = 'present'), 0),
    coalesce(count(*) filter (where a.status = 'absent'), 0),
    coalesce(count(*) filter (where a.status = 'leave'), 0),
    coalesce(count(*) filter (where a.status = 'half_day'), 0),
    coalesce(sum(a.overtime_hours), 0)
  into present_days, absent_days, leave_days, half_days, overtime_hours
  from public.attendance a
  where a.employee_id = p_employee_id
    and a.date between p_from and p_to;

  select
    coalesce(sum(w.earning), 0),
    coalesce(sum(greatest(w.quantity - w.rejected_quantity, 0)), 0)
  into piece_earnings, garments_completed
  from public.work_assignments w
  where w.employee_id = p_employee_id
    and w.status = 'completed'
    and w.completed_at::date between p_from and p_to;

  select coalesce(sum(amount), 0) into advance_outstanding
  from public.salary_advances
  where employee_id = p_employee_id and settled_in is null;

  base_salary      := case when emp.employment_type = 'salary'
                           then emp.monthly_salary else 0 end;
  overtime_amount  := overtime_hours * hourly;
  -- Ghair haazri aur aadha din ki kaat.
  absent_deduction := (absent_days * per_day) + (half_days * per_day * 0.5);

  return next;
end;
$$;


-- Worker performance — productivity score ke saath.
create or replace view public.worker_performance as
select
  w.employee_id,
  w.business_id,
  count(*)                                        as total_assignments,
  coalesce(sum(w.quantity), 0)                    as total_quantity,
  coalesce(sum(w.rejected_quantity), 0)           as rejected_quantity,
  count(*) filter (where w.damage_reported)       as damage_reports,
  count(*) filter (where w.status = 'completed')  as completed_count,
  count(*) filter (
    where w.status = 'completed'
      and w.expected_completion is not null
      and w.completed_at > w.expected_completion
  )                                               as delayed_count,
  coalesce(sum(w.earning), 0)                     as total_earning,
  avg(
    case when w.completed_at is not null and w.started_at is not null
    then extract(epoch from (w.completed_at - w.started_at)) / 3600 end
  )                                               as avg_hours
from public.work_assignments w
where w.employee_id is not null
group by w.employee_id, w.business_id;


-- supplier_balances mein work slips bhi shamil karo — warna outsourced
-- washer ka dues hamesha 0 dikhta.
create or replace view public.supplier_balances as
select
  s.id           as supplier_id,
  s.business_id,
  s.name,
  s.opening_balance
    + coalesce(po.total_ordered, 0)
    + coalesce(ws.total_slips, 0)
    - coalesce(pay.total_paid, 0)              as balance,
  coalesce(po.total_ordered, 0)
    + coalesce(ws.total_slips, 0)              as total_purchased,
  coalesce(pay.total_paid, 0)                  as total_paid
from public.suppliers s
left join (
  select supplier_id, sum(total) as total_ordered
  from public.purchase_orders
  where status = 'received'
  group by supplier_id
) po on po.supplier_id = s.id
left join (
  select supplier_id, sum(total_amount) as total_slips
  from public.vendor_work_slips
  where status in ('returned', 'partial')
  group by supplier_id
) ws on ws.supplier_id = s.id
left join (
  select supplier_id, sum(amount) as total_paid
  from public.supplier_payments
  group by supplier_id
) pay on pay.supplier_id = s.id;


-- ────────────────────────────────────────────────────────────────────────────
-- 8. RLS
-- ────────────────────────────────────────────────────────────────────────────
do $$
declare t text;
begin
  foreach t in array array[
    'piece_rates', 'attendance', 'leave_requests', 'vendor_rates',
    'vendor_work_slips', 'work_assignments', 'salary_advances', 'payslips'
  ]
  loop
    execute format('alter table public.%I enable row level security', t);
    execute format('drop policy if exists %I on public.%I', t || '_rw', t);
    execute format($f$
      create policy %I on public.%I for all to authenticated
      using (business_id = public.current_business_id())
      with check (business_id = public.current_business_id())
    $f$, t || '_rw', t);
  end loop;
end $$;

-- Slip items parent slip ke through.
alter table public.vendor_work_slip_items enable row level security;

drop policy if exists vendor_work_slip_items_rw on public.vendor_work_slip_items;
create policy vendor_work_slip_items_rw on public.vendor_work_slip_items
  for all to authenticated
  using (exists (select 1 from public.vendor_work_slips s
                 where s.id = vendor_work_slip_items.slip_id
                   and s.business_id = public.current_business_id()))
  with check (exists (select 1 from public.vendor_work_slips s
                      where s.id = vendor_work_slip_items.slip_id
                        and s.business_id = public.current_business_id()));


-- ============================================================================
-- DONE.
--
-- Piece rate ka default set karne ke liye (employee_id null = sab ke liye):
--
--   insert into public.piece_rates (business_id, garment_category, work_type, rate)
--   values
--     (public.current_business_id(), 'Shirt', 'iron', 20),
--     (public.current_business_id(), 'Pant',  'iron', 25),
--     (public.current_business_id(), 'Suit',  'iron', 80),
--     (public.current_business_id(), 'Coat',  'iron', 100),
--     (public.current_business_id(), 'Blanket','iron', 150);
-- ============================================================================
