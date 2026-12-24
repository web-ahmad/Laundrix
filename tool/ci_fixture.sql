-- ONLY for CI on an empty disposable PostgreSQL runner. Never use in Supabase.
begin;
create role anon;
create role authenticated;
create schema auth;
create function auth.uid() returns uuid language sql as 'select null::uuid';
create table auth.users (id uuid primary key, email text, email_confirmed_at timestamptz);
create table auth.identities (id uuid primary key);
create schema storage;
create table storage.buckets (id text primary key, name text, public boolean);
create table storage.objects (bucket_id text);
