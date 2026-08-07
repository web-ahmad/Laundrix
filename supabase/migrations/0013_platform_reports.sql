-- ============================================================================
-- LaundryPro AI — Platform reports (Super Admin)
-- ============================================================================
-- 0012_super_admin_user_control.sql ke baad chalayein. Idempotent hai.
--
-- Super Admin dusre business ke orders seedha nahi parh sakta — RLS har row
-- ko us ke apne business tak mehdood rakhti hai, aur wo bilkul theek hai.
-- Platform-level report ke liye ek security definer function chahiye jo
-- pehle role check kare, phir aggregate laut aaye. Sirf jama shuda numbers
-- bahar aate hain, kisi business ka raw data nahi.
-- ============================================================================

create or replace function public.get_platform_report(
  p_from timestamptz,
  p_to   timestamptz
)
returns table (
  business_id        uuid,
  business_name      text,
  is_active          boolean,
  users_count        bigint,
  orders_count       bigint,
  gross_sales        numeric,
  collected          numeric,
  outstanding        numeric
)
language plpgsql
stable security definer set search_path = public
as $$
begin
  -- Role check pehle — warna security definer sab kuch khol deta.
  if not exists (
    select 1 from public.users
    where auth_uid = auth.uid() and role = 'super_admin'
  ) then
    raise exception 'Only Super Admins can perform this action';
  end if;

  return query
  select
    b.id,
    b.name,
    coalesce(b.is_active, true),
    coalesce(u.cnt, 0)      as users_count,
    coalesce(o.cnt, 0)      as orders_count,
    coalesce(o.gross, 0)    as gross_sales,
    coalesce(o.paid, 0)     as collected,
    coalesce(o.due, 0)      as outstanding
  from public.businesses b
  left join (
    select business_id, count(*) as cnt
    from public.users
    group by business_id
  ) u on u.business_id = b.id
  left join (
    select
      business_id,
      count(*)                        as cnt,
      sum(total_amount)               as gross,
      sum(paid_amount)                as paid,
      sum(outstanding_amount)         as due
    from public.orders
    where created_at between p_from and p_to
    group by business_id
  ) o on o.business_id = b.id
  order by coalesce(o.gross, 0) desc;
end;
$$;


-- ============================================================================
-- DONE.
--
-- Test (Super Admin ban kar):
--   select * from public.get_platform_report(
--     date_trunc('month', now()), now()
--   );
-- ============================================================================
