# PayTrack — Mobile Frontend (Flutter/Dart)

A **100% offline standalone** Flutter implementation of the PayTrack mobile app UI,
built to match modern retail bookkeeping workflows. Everything runs on
local persistent storage — no backend servers or internet connection required.

## Screens implemented

| Screen | Notes |
|---|---|
| **Home** | Store dashboard, today's sales, collection rate, quick actions, and recent activity with product items |
| **Record a sale** | Quick catalog item selector & voice transcript mode with instant draft confirmation |
| **Ledger** | Grouped by date (Today, Yesterday, 16 Dec 2026), full calendar date & date-range filter, search by customer/product/date, transaction tiles showing products bought |
| **Payment review** | Match incoming unmatched UPI payments with pending transactions |
| **Business insights** | Dynamic revenue trend charts with 7 Days, 1 Month, 1 Year & Calendar Range selectors, live PayTrack Credit & Business Health score |
| **Customers** | Dynamically derived customer directory with status badges and aggregated purchases |

All amounts use Indian rupee formatting (e.g. `₹12,840`, `₹1,84,500`) via the
`intl` package's `en_IN` locale.

## Project structure

```
lib/
  main.dart                 # App entry point
  theme/                    # Colors, text styles, ThemeData
  models/                   # Transaction, Customer, ApiModels
  services/                 # LocalDataService, ApiService, CatalogService
  screens/                  # Home, Ledger, Insights, Customers, RecordSale, etc.
  widgets/                  # Reusable pieces: AppCard, StatusBadge, TransactionTile, PayTrackAppBar, charts
  assets/images/            # App logo and visual assets
```

## Running the project

1. Open the project folder in **Android Studio** or **VS Code** (with the Flutter & Dart extensions installed).
2. Run:
   ```bash
   flutter pub get
   ```
3. Connect an Android device or start an emulator, then:
   ```bash
   flutter run
   ```

### Android

The `android/` folder includes a standard Flutter Gradle project (Kotlin
`MainActivity`, manifest, launcher icons, themes) targeting `minSdk 21`.
This is the primary, fully-supported target.

## Notable implementation details

- **Zero-leak, Clean-Slate Security**: Starts with empty on-device storage. No old test data or hardcoded mock customers.
- **Dynamic Charting**: Smooth area gradient line chart with automatic spacing for 7-day, 30-day, and 12-month views.
- **Calendar & Date Range Filters**: Grouping by Today, Yesterday, and formatted dates (e.g., 16 Dec 2026), plus date-range search.
- **Product Tracking**: Transaction rows prominently feature product items and quantities alongside customer names.
- **Publication-Ready**: Fully completed Business Health & Credit Intelligence section with no "coming soon" placeholders.
