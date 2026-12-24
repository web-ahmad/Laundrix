# Laundrix

[![Flutter and database checks](https://github.com/web-ahmad/Laundrix/actions/workflows/flutter.yml/badge.svg?branch=main)](https://github.com/web-ahmad/Laundrix/actions/workflows/flutter.yml)
[![License MIT](https://img.shields.io/badge/license-MIT-146b55)](LICENSE)

Laundrix is a Flutter app for laundry and dry-cleaning shops. A receptionist can price a basket, record payment and send work to the team. Staff follow orders through washing, ironing and packing. Owners can compare billed sales with payments received.

The app uses Supabase for authentication, PostgreSQL and file storage. The Flutter package is `laundrypro` and some screens still say **LaundryPro AI**.

**Development preview.** Use a separate test project with fictional data. The default registration flow uses a shared business ID. Review access policies and test isolation before using customer data or hosting multiple businesses.

## Try it

Use Flutter 3.44.0 with Dart 3.12 and an Android emulator or a connected phone. Run these commands in PowerShell or a terminal.

```sh
git clone https://github.com/web-ahmad/Laundrix.git
cd Laundrix
flutter doctor
flutter pub get
flutter test
```

The unit tests run without a Supabase account. For the mobile app, follow the [database and first owner guide](docs/setup.md), then run:

```sh
flutter run --dart-define-from-file=config.local.json
```

If you see a setup message, check the two values in the file and rebuild. Hot reload does not replace compile-time settings.

## Walk through an order

1. Sign in as the test owner and check **Services & Pricing**.
2. Open the point of sale and add sample garments. Compare the subtotal with the configured price list.
3. Try the seeded coupon `WELCOME10` on an eligible order of Rs. 1,000. The expected discount is Rs. 100 before other adjustments.
4. Record a partial payment. Compare the order total in sales reporting with the amount actually received in finance.
5. Use separate test accounts to check the staff and customer views. Confirm a second customer cannot see the first customer's order.

This is a manual test plan. [Automated checks](.github/workflows/flutter.yml) cover a smaller set of behaviors.

## Find your way around

| Area | Start here | What to look for |
| --- | --- | --- |
| Login and roles | [Authentication](lib/features/auth) and [routing](lib/core/router/app_router.dart) | Session restore, role keys and dashboards |
| Checkout | [POS](lib/features/pos) and [coupons](lib/features/settings/domain/entities/coupon_entity.dart) | Price calculation, limits and tender |
| Operations | [Inventory](lib/features/inventory) and [workforce](lib/features/workforce) | Stock movements and pay records |
| Reporting | [Reports](lib/features/reports) and [finance](lib/features/finance) | Sales versus cash receipts |
| Database | [Fresh setup](supabase/COMPLETE_SETUP.sql) | Tables, policies, functions and sample data |

[Contributing](CONTRIBUTING.md) · [Security](SECURITY.md) · [Changes](CHANGELOG.md) · [MIT license](LICENSE)

Third-party packages retain their own licenses. Keep their notices when distributing a build.
