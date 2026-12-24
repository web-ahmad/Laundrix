# Set up a local development build

## 1. Prepare a fresh Supabase project

Use a disposable project. The [complete SQL script](../supabase/COMPLETE_SETUP.sql) creates a sample business, branch, services and coupon. It also changes constraints and policies. Never run it as an upgrade on an existing shop. The numbered migrations are historical and should not be applied alongside the complete script.

In the project's SQL Editor, review and run the complete script once. If it fails, record the first error and line number before retrying on a fresh project. Never run the files in `tool/` against Supabase.

Check the project before adding any data:

```sql
select tablename from pg_tables
where schemaname = 'public' and not rowsecurity;

select count(*) as sample_services from public.services;
```

Investigate every table in the first result. A positive service count confirms the sample price list loaded. Having row security enabled alone does not verify the policies.

## 2. Create the first test owner

In **Authentication → Users**, create a confirmed test account you control with a unique password. Copy its UUID. In the SQL Editor, replace the placeholder below with that exact UUID. This links a new account to the sample shop only. It refuses to replace an existing owner or profile.

```sql
do $$
declare
  uid_to_link uuid := 'REPLACE_WITH_AUTH_USER_UUID';
  shop uuid := '00000000-0000-0000-0000-000000000001';
begin
  update public.businesses set owner_id = uid_to_link
    where id = shop and owner_id is null;
  if not found then raise exception 'Sample shop missing or already linked'; end if;

  insert into public.users (auth_uid, email, name, role, business_id, branch_id, is_active)
    select id, email, 'Test Owner', 'business_owner', shop,
           '00000000-0000-0000-0000-000000000101'::uuid, true
    from auth.users where id = uid_to_link and email_confirmed_at is not null;
  if not found then raise exception 'Confirmed auth account required'; end if;
end $$;
```

## 3. Configure Flutter

From the repository root on Windows:

```powershell
Copy-Item config.example.json config.local.json
```

On macOS or Linux use `cp config.example.json config.local.json`. Fill in the project URL and **publishable** key from your test project's settings. The local file is ignored by Git. These values are embedded in the app. Never use a secret key, service-role key or database password.

```sh
flutter devices
flutter run --dart-define-from-file=config.local.json
```

Select Business Owner and sign in. If the dashboard does not load, verify email confirmation, the matching `public.users.auth_uid`, the active flag, role and business. Keep access policies enabled while debugging.

## Existing installations

Previous builds used constants. Supply the two settings on every subsequent build, including CI builds. See [security notes](../SECURITY.md) before reusing a database.
