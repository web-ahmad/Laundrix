-- 0006_multitenant_pricing.sql

-- Add branch_id to services table to support branch-specific pricing
alter table public.services
add column if not exists branch_id uuid references public.branches(id) on delete cascade;

-- Create index for performance
create index if not exists services_branch_idx on public.services(branch_id);

-- Update RLS for services to allow branch filtering logic if needed
-- The existing RLS policy allows select based on business_id.
-- We will update the using_expr for services in the foundation script via an override here,
-- but since the old RLS was: business_id = public.current_business_id(), it already allows reading all services for the business.
-- When the app queries, it will filter `branch_id.is.null` or `branch_id.eq(my_branch)`.

-- However, if we want strict RLS for services similar to orders:
drop policy if exists "allow_select" on public.services;
drop policy if exists "allow_insert" on public.services;
drop policy if exists "allow_update" on public.services;
drop policy if exists "allow_delete" on public.services;

create policy "services_select" on public.services for select using (
  business_id = public.current_business_id() and (
    public.can_see_whole_business()
    or branch_id is null
    or branch_id = public.current_branch_id()
  )
);

create policy "services_insert" on public.services for insert with check (
  business_id = public.current_business_id() and (
    public.current_role_key() in ('super_admin', 'owner', 'manager')
  )
);

create policy "services_update" on public.services for update using (
  business_id = public.current_business_id() and (
    public.current_role_key() in ('super_admin', 'owner', 'manager')
  )
);

create policy "services_delete" on public.services for delete using (
  business_id = public.current_business_id() and public.current_role_key() in ('super_admin', 'owner')
);
