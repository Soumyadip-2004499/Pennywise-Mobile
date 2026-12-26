# PennyWise Mobile (Flutter Android)

The dedicated Android mobile companion for **PennyWise** — a personal finance command center built with **Flutter**, styled with a **Liquid Glass** translucent interface across Light, Dark, and System themes.

## Key Features
- **Persistent Multi-User Auth Gate:** Prompts for **Login** or **Create Account** on fresh install or after logout, stores your session locally via `SharedPreferences` so reopening launches straight into your workspace, and uses cross-platform `sha256$1024` salted password hashing compatible with the PennyWise web app.
- **Personalized Welcome & Single-Circle Reveal:** Displays `"Welcome back"` with your custom welcome name before transitioning into the Overview screen through a single expanding center circle.
- **Overview Command Center:** Real-time Total Income, Total Expenses, Available Balance, Period Savings, automated **Smart Spending Insights**, and cashflow summaries.
- **Transactions Ledger:** Filter by `7D`, `This Month`, `Last Month`, `3M`, `This Year`, `All`, or `Custom` date ranges, search entries, add/edit/delete transactions, and export sanitized CSV reports protected against spreadsheet formula injection.
- **Monthly Budget Guardrails:** Configure overall monthly caps and category limits with automated alerts at `50%`, `75%`, `90%`, and `100%` utilization.
- **Financial Analytics:** Interactive 6-month and 12-month bar, area, and category donut charts powered by `fl_chart`.
- **Categories & Backups:** 19 default categories plus custom category creation/reassignment on deletion, JSON backup export/restore, and Sample Data onboarding.
- **Offline-First + Supabase Sync:** Works completely offline locally on your phone and supports live Supabase cloud synchronization (with editable Supabase URL, anon key, and built-in SQL schema setup in **Settings**).

## Tech Stack
- **Framework:** Flutter (`material_ui`, `provider`)
- **Backend & Storage:** `supabase` + `shared_preferences`
- **Charts & Utilities:** `fl_chart`, `crypto`, `intl`, `file_picker`, `share_plus`, `path_provider`, `http`

## Build Release APK
```bash
flutter pub get
flutter test
flutter build apk --release
```

---
© 2026 PennyWise. All rights reserved. Owned by Soumyadip
