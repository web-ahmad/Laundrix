do $$
begin
  if exists (select 1 from public.users) or exists (select 1 from auth.users) then
    raise exception 'The setup must not provision login accounts';
  end if;
  if not exists (select 1 from public.services) then
    raise exception 'Missing sample services';
  end if;
  if exists (select 1 from pg_tables where schemaname = 'public'
             and tablename in ('users', 'orders', 'customers') and not rowsecurity) then
    raise exception 'Expected row security on customer and account data';
  end if;
  if exists (select 1 from (values ('anon'), ('authenticated')) as roles(role_name)
             where has_function_privilege(role_name::name,
               'public.ensure_auth_user(text,text,text,text,uuid,uuid)', 'execute')) then
    raise exception 'Internal account provisioning must be private';
  end if;
end $$;
insert into auth.users values ('11111111-1111-1111-1111-111111111111', 'test@example.invalid', now());

