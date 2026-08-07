# LaundryPro AI — Enterprise Laundry & Dry Cleaning Management System

Flutter (mobile-first) SaaS platform for laundromats, with **Supabase** as the
backend (PostgreSQL + Auth + Storage + Realtime).

---

## Setup

```bash
flutter pub get
flutter run
```

### ⚠️ Database migration (ek baar zaroori hai)

App chalane se pehle Supabase SQL Editor mein ye file paste kar ke run karein:

```
supabase/migrations/0001_foundation.sql
supabase/migrations/0002_pos_billing.sql
supabase/migrations/0003_inventory_finance.sql
supabase/migrations/0004_workforce_payroll.sql
supabase/migrations/0005_notifications.sql
supabase/migrations/0006_multitenant_pricing.sql
supabase/migrations/0007_admin_create_owner.sql
supabase/migrations/0008_super_admin_stats.sql
supabase/migrations/0009_saas_features.sql
supabase/migrations/0010_align_to_spec.sql
supabase/migrations/0011_nearby_branches.sql
supabase/migrations/0012_super_admin_user_control.sql
supabase/migrations/0013_platform_reports.sql
supabase/migrations/0014_customer_portal.sql
```

Ye migration:
- `businesses` table banati hai (multi-tenancy ki base)
- `business_id` / `branch_id` ko text (`'biz_1'`) se real UUID foreign keys pe migrate karti hai
- Order number ke liye DB sequence + trigger lagati hai (duplicate order numbers rokti hai)
- Missing columns add karti hai (branch GPS, customer default branch, order pickup date etc.)
- **Row Level Security (RLS) ON karti hai** — is ke baghair app ki publishable key
  se koi bhi aap ka pura database parh sakta hai

Verify karne ke liye:

```sql
select tablename, rowsecurity from pg_tables
where schemaname = 'public' order by tablename;
```
Har table pe `rowsecurity = true` hona chahiye.

---

## Login

Auth **real Supabase Auth** hai — koi mock credentials nahi. User `users` table
mein apni row ke saath hona chahiye, aur us row ka `auth_uid` Supabase Auth user
se match karna chahiye.

| Role | `users.role` | Dashboard |
|---|---|---|
| Super Admin | `super_admin` | `/super-admin` |
| Business Owner | `business_owner` | `/owner` |
| Branch Manager | `branch_manager` | `/manager` |
| Reception | `reception` | `/reception` |
| Washer | `washer` | `/washer` |
| Iron Staff | `iron_staff` | `/iron-staff` |
| Packing Staff | `packing_staff` | `/packing` |
| Delivery Rider | `delivery_rider` | `/delivery` |
| Customer | `customer` | `/customer` |

Business Owner ke sign up karne pe us ka apna `businesses` row bhi ban jata hai.
Staff owner ke through banta hai (Employees → Add Employee), aur automatically
owner ke business/branch se attach hota hai.

---

## Architecture

Feature-wise Clean Architecture:

```
lib/
  core/
    constants/   app_constants.dart      — app + default tenant IDs
    router/      app_router.dart         — routes + role-based guards
    theme/                               — light/dark theme
  features/<feature>/
    domain/entities/                     — plain Dart models
    presentation/providers/              — Riverpod state + Supabase queries
    presentation/screens/                — UI
  shared/widgets/                        — LP* reusable components
supabase/migrations/                     — SQL migrations
```

### Tenant scoping

Har DB query business/branch se filter honi chahiye. Ye providers use karein
(`features/auth/presentation/providers/auth_provider.dart`):

| Provider | Kya deta hai |
|---|---|
| `currentBusinessIdProvider` | Logged-in user ka business ID |
| `currentBranchIdProvider` | Logged-in user ka branch ID (null ho sakta hai) |
| `scopedBranchIdProvider` | Owner/Admin ke liye `null` (saare branches), staff ke liye apna branch |

Naya provider likhte waqt hamesha `.eq('business_id', _businessId)` lagayein —
RLS second line of defence hai, pehli line query khud honi chahiye.

### App startup

`appStartupProvider` Supabase session restore karta hai. Splash screen is ka
intezar karti hai — is ke baghair logged-in user bhi login screen pe chala jata hai.

---

## Roadmap

| Phase | Kaam | Status |
|---|---|---|
| 1 | Foundation — multi-tenancy, session, RLS, route guards | ✅ Done |
| 2 | POS complete — scanner, tax, coupon, split payment, PDF/thermal invoice | ✅ Done |
| 3 | Inventory + Finance real data layer | ✅ Done |
| 4 | Notifications — in-app Realtime, DB triggers, unread badge | 🔄 In Progress |
| 5 | Workforce & Payroll — salary / piece-rate / vendor | ✅ Done |
| 6 | Reports & Analytics | ✅ Done |
| 7 | CRM — complaints, tickets, loyalty, campaigns | ⬜ |
| 8 | Security — biometric, 2FA, audit logs, offline sync | ⬜ |
| 9 | AI features | ⬜ |
| 10 | Branding / white-label | ⬜ |

---

## Notes

- Maps: `flutter_map` (OpenStreetMap) — Google Maps par shift karna ho to API key chahiye.
- Notifications: filhal WhatsApp deep-link (staff manually bhejta hai). Automatic
  messaging ke liye WhatsApp Business API chahiye.
- `firebase_core`, `firebase_messaging`, `hive_flutter`, `signature` — pubspec
  mein hain magar abhi use nahi ho rahe (Phase 4–8 mein wire honge).
- Billing settings (tax %, membership discounts, coupons): Settings → Billing & Tax.
- Inventory ka stock kabhi seedha update na karein — hamesha
  `inventory_transactions` mein row daalein, DB trigger stock khud jama karta hai.
- Finance ki revenue `order_payments` se aati hai (jo waqai wasool hua), orders ke
  total se nahi — warna udhaar pe diya order bhi aamdani ban jata.
- Excel export CSV format mein hai (Excel ise seedha kholta hai, koi extra package nahi chahiye).
- Piece-rate ki kamai `work_assignments` se banti hai. Rate assignment ke waqt
  snapshot ho jata hai — baad mein rate list badalne se purani kamai nahi badalti.
- Payslip 'paid' hote hi DB trigger salary ko expense bana deta hai, warna
  P&L mein tankhwah nazar hi nahi aati.
- Outsourced washer bhi `suppliers` table mein hain (`supplier_type = 'service'`),
  taake material aur service dono vendors ka dues ek hi jagah dikhe.
- Reports: 8 types (sales, branch, employee, customer, service, payment, tax,
  inventory). Nayi report add karne ke liye `ReportRepository` mein ek builder
  likhein jo `ReportResult` de — screen, chart, PDF aur CSV khud kaam karenge.
- Sales report order banne ki tareekh pe hai (accrual); Finance screen
  `order_payments` pe hai (cash-basis). Dono jaan bujh kar alag hain.
- Super Admin ki platform report `get_platform_report()` RPC se aati hai —
  RLS use dusre business ke orders seedha nahi parhne deti, aur wo theek hai.
- Customer portal: customer sirf apna data dekhta hai (`can_access_order()`
  ek hi jagah tay karta hai ke kaun sa order kis ko dikhe).
- Online order `place_online_order()` RPC se banta hai — qeemat server par
  ginti jati hai, client se aaya hua total qabool nahi hota.
- Customer ka data `customers.auth_uid` se milta hai, phone/email match se nahi.