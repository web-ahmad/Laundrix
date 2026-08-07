-- ============================================================================
-- LaundryPro AI — Super Admin user control
-- ============================================================================
-- 0011_nearby_branches.sql ke baad chalayein. Idempotent hai.
--
-- Masla: 0008 ne Super Admin ko saare users *dekhne* ki ijazat de di thi,
-- magar *update* ki policy purani hi rahi — us mein sirf apne business ka
-- shart tha. Is liye Super Admin dusre business ke user ko band/bahaal
-- nahi kar sakta tha; UI ka toggle chalta magar DB chup-chaap rok deta.
-- ============================================================================


-- ────────────────────────────────────────────────────────────────────────────
-- 1. users — Super Admin har business ke user ko update kar sake
-- ────────────────────────────────────────────────────────────────────────────
drop policy if exists users_update on public.users;
create policy users_update on public.users for update to authenticated
  using (
    auth_uid = auth.uid()                                   -- apni profile
    or (business_id = public.current_business_id()          -- apne business ka staff
        and public.can_see_whole_business())
    or public.current_role_key() = 'super_admin'            -- platform admin
  );

drop policy if exists users_delete on public.users;
create policy users_delete on public.users for delete to authenticated
  using (
    (business_id = public.current_business_id() and public.can_see_whole_business())
    or public.current_role_key() = 'super_admin'
  );


-- ────────────────────────────────────────────────────────────────────────────
-- 2. businesses — sirf Super Admin suspend/bahaal kare
-- ────────────────────────────────────────────────────────────────────────────
-- 0001 ki policy owner ko bhi apna business update karne deti hai (naam,
-- tax wagera) — wo theek hai. Yahan sirf ye yaqeeni banate hain ke policy
-- mojood hai.
drop policy if exists businesses_update on public.businesses;
create policy businesses_update on public.businesses for update to authenticated
  using (
    (id = public.current_business_id()
     and public.current_role_key() in ('business_owner', 'super_admin'))
    or public.current_role_key() = 'super_admin'
  );


-- ============================================================================
-- DONE.
--
-- Band kiya hua user login na kar sake — ye check app ki taraf
-- _loadUserProfile() mein lagta hai (users + businesses ka is_active ek hi
-- query mein aata hai), taake mantiq do jagah alag alag na rahe.
-- ============================================================================
