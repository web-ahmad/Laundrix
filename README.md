# LaundryPro AI - Enterprise Laundry Management System

This is a **Flutter-first, mobile-only** SaaS platform designed for laundromats.
The entire frontend UI/UX architecture has been completed, featuring a clean, modular structure.

## How to Run the App

1. **Prerequisites:**
   - Flutter SDK installed on your machine.
   - An Android Emulator, iOS Simulator, or a physical device connected via USB/Wi-Fi debugging.

2. **Run the App:**
   Open your terminal in the `laundrypro` folder and run:
   ```bash
   flutter pub get
   flutter run
   ```

## How to Login (Mock Data)

Currently, the app is completely detached from a real backend database. It uses **Mock Providers** (in-memory state) so you can test the UI without needing internet or a database.

When you launch the app, you will see the `LoginScreen`. You can use any credentials to log in, but for the best experience, use the following roles to see different parts of the app:

*   **Owner Login:**
    *   **Email:** `owner@laundry.com`
    *   **Password:** `123456`
    *   *What it does:* Opens the full **Owner Dashboard** with AI Insights, Business Settings, and Employee Management.

*   **Manager Login:**
    *   **Email:** `manager@laundry.com`
    *   **Password:** `123456`
    *   *What it does:* Opens the Manager view (can manage orders and employees, but limited settings).

*   **Employee/Staff Login:**
    *   **Email:** `staff@laundry.com`
    *   **Password:** `123456`
    *   *What it does:* Opens the **POS (Point of Sale)** screen directly for taking new orders.

*   **Customer Portal Login:**
    *   **Email:** `customer@demo.com`
    *   **Password:** `123456`
    *   *What it does:* Opens the customer tracking portal.

## Next Steps: Connecting the Backend (Supabase)

To make this app functional for the real world, you need to connect it to a backend. The architecture is specifically designed for **Supabase**.

Here is what you need to do next:

1.  **Create a Supabase Project:** Go to supabase.com and create a new project.
2.  **Database Schema:** Create tables for `users`, `orders`, `customers`, `employees`, and `inventory`.
3.  **Authentication:** Enable Email/Password auth in Supabase.
4.  **Connect Flutter to Supabase:**
    *   In `lib/main.dart`, uncomment and initialize Supabase:
        ```dart
        await Supabase.initialize(
          url: 'YOUR_SUPABASE_URL',
          anonKey: 'YOUR_SUPABASE_ANON_KEY',
        );
        ```
5.  **Replace Mock Providers:** Go into the `lib/features/*/presentation/providers/` folders and replace the hardcoded dummy data with real Supabase database queries.

## Architecture Guide

This project follows **Clean Architecture** organized by feature:
*   `lib/core/` - Global themes, routing (`app_router.dart`), and constants.
*   `lib/features/` - Each feature (auth, dashboard, pos, orders) has its own isolated folder.
*   `lib/shared/` - Reusable UI components like buttons and badges.
