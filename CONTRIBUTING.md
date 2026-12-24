# Contributing to Laundrix

Start with the [setup guide](docs/setup.md). Most changes to domain logic need only Flutter. For changes to login, checkout or storage, use a disposable Supabase project with synthetic accounts.

## A first contribution

Pick a reproducible issue or propose a small change. Good starting points include a missing validation case, a clearer empty state or a test for a report calculation. For a new feature, describe the shop role, what the user needs to do and the expected result before building a large change.

1. Fork the repository, clone your fork and create a branch with `git switch -c fix/short-description`.
2. Keep the change focused. Put tests under `test/` and add a failing example for a bug before fixing it.
3. Run `flutter pub get`, `flutter test` and `flutter analyze`. Format only the Dart files you touched. Commit dependency lock changes only when intentional.
4. Open a pull request against `main`. Describe the previous behavior, the change, the checks run and anything still untested. Include sanitized screenshots for UI changes.

## Project conventions

- Keep domain calculations independent of Flutter widgets and database calls. Expose screen state through Riverpod providers.
- Use the business and branch providers in [auth_provider.dart](lib/features/auth/presentation/providers/auth_provider.dart). Check access on the server as well. A route guard only controls navigation.
- Record inventory movements through the stock ledger. Report cash received from payments separately from invoiced sales.
- When changing SQL, explain how to upgrade existing installations, how to roll back and what happens to current data. Update the fresh setup and database checks where applicable.
- Never include real customer records, credentials, local configuration or production logs. Follow [SECURITY.md](SECURITY.md) for sensitive reports.

## What CI covers

GitHub Actions runs Flutter tests and analysis. A separate PostgreSQL job creates temporary stand-ins for Supabase Auth and Storage, loads the schema, checks initial data and exercises the README's linked owner setup. It rolls back all rows. The stand-ins do not simulate Supabase login, network requests or full access-control behavior.

Be respectful in reviews. Describe the behavior you observed, explain why it matters and suggest a way to verify a fix. Submit only work you have permission to share under the [MIT license](LICENSE).
