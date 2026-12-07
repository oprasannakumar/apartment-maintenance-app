# Apartment Maintenance Manager

A Flutter mobile application for managing apartment society finances, monthly flat maintenance collections, expense logs, ad-hoc exigency drives, important service contacts, and real-time resident read-only sharing backed by Google Sheets.

---

## Key Features

### Admin Mode
- **Dashboard Overview:** Live society current balance (`Opening Balance + Total Inflow − Total Expenses`), Collection & Occupancy Overview with progress bar, monthly Expense Breakdown by category, Active Exigency Fund banner, Recent Expense Logs, and quick access to Important Contacts.
- **Maintenance Tracker:**
  - Floor-by-floor 4-column flat grid (`101–104` through `501–504` or configured layout) with compact tiles and ascending/descending floor order toggle.
  - **Per-Month Occupancy with Automatic Carry-Forward:** Mark any flat as **Occupied (Owner / Tenant)** or **Vacant** for a specific month; the status carries forward automatically to future months until changed, without altering past months.
  - **Previous-Month Fee Calculation:** Monthly maintenance fees are calculated using each flat's occupancy status from the **previous month**.
  - Record payments with custom amount, payment mode (`UPI`, `Cash`, `Bank Transfer`, `Cheque`), selectable **Date Paid**, and remarks; **Mark All Paid** bulk action; and formatted **Share Report** via WhatsApp/SMS.
- **Expense Logs & Exigency Utilization Tracking:**
  - Categorized expense logging (`Watchman Salary`, `Electricity Bill`, `Lift Maintenance`, `Diesel for Generator`, `Water Tanker / Motor`, `Sweeper / Cleaning`, `Plumbing & Repairs`, `Security & CCTV`, `Miscellaneous`).
  - Tap any expense log to view full read-only details; edit or delete via the menu.
  - Optional **Link to Exigency Fund** to track exigency spending separately from regular maintenance.
- **Exigency Collections:**
  - Create ad-hoc collection drives with quick presets (`Borewell Repair Fund`, `Lift Battery Inverter`, `Festival Celebration`, `Water Tank Cleaning`, `CCTV Security System`, `Building Painting`) and live target calculation.
  - Track **Collected**, **Spent**, and **Remaining** per fund, toggle flat payments, and share formatted exigency reports.
- **Owner, Tenant & Important Contacts:**
  - Store **Owner Name & Phone**, conditional **Tenant Name & Phone** (shown only when occupied by a tenant), and unlimited **Important Contacts** (`Electrician`, `Plumber`, `Lift Maintenance`, `Watchman`, etc.) with **one-tap calling**.
- **Google Sheets Backup, Sync & Restore:**
  - Auto-syncs `Settings`, `Flats`, `Maintenance` (all months with payment dates), `Expenses`, `Exigency_Index`, individual Exigency Fund sheets (Column 1 = Flat Number, Column 2 = Paid/Pending), and `Important_Contacts` to a Google Sheet (`Apartment Maintenance Backup`).

### Resident View-Only Mode
- Residents join using the **Resident Sheet ID** (copied from Admin Settings) via **Join as Resident (Invite Link)** on the welcome screen.
- **Auto-Refresh:** Automatically pulls the latest data from Google Sheets at startup and every **5 seconds** in the background.
- **Read-Only Protection:** All create, edit, delete, and sync-write controls are disabled/hidden while keeping full read-only visibility of Dashboard, Maintenance, Expense Details, Exigency Collections, Owner/Tenant phone numbers, Important Contacts, and one-tap calling.

---

## How to Use

### For Admins (Secretary / Treasurer)
1. **Initial Setup:** Launch the app, enter your Society Name, Total Floors, Flats per Floor, Occupied/Vacant monthly rates, and Current Opening Balance, then tap **Launch Maintenance App**.
   - *(If reinstalling after a wipe, tap **Restore from Google Sheets** on the welcome screen instead.)*
2. **Connect Google Sheets:** Go to **Settings → Google Sheets Backup & Sync → Connect Google Account**, then tap **Sync Now** to create/link `Apartment Maintenance Backup`.
3. **Manage Flats & Contacts:**
   - Open **Settings → Flats & Resident Directory** (or tap the edit icon on any flat's payment sheet) to set Owner/Tenant names, phone numbers, and default occupancy.
   - Open **Settings → Important Contacts** (or **Dashboard → Important Contacts**) to add service numbers like Electrician, Plumber, and Lift Maintenance.
4. **Record Monthly Maintenance:**
   - Open **Maintenance**, select the month, and tap any flat to mark **PAID / PENDING**, choose the **Date Paid**, and update **Occupied / Vacant** or **Owner / Tenant** status for that month.
   - Tap the **Share** icon to send a formatted WhatsApp/SMS report.
5. **Invite Residents (Read-Only):**
   - Go to **Settings → Google Sheets Backup & Sync** and tap **Resident Sheet ID (Tap to copy)** to copy the Sheet ID and enable read-only Drive access, then share that Sheet ID in your society group.

### For Residents (View-Only)
1. Download and install the APK from the [Releases](https://github.com/oprasannakumar/apartment-maintenance-app/releases) page.
2. On the welcome screen, tap **Join as Resident (Invite Link)**, paste the **Sheet ID** shared by your admin, and sign in with your Google Account.
3. Browse Dashboard, Maintenance, Expense Details, Exigency Collections, and Important Contacts—updates sync automatically on launch and every 5 seconds.

---

## Tech Stack

| Layer | Technology / Package | Purpose |
| :--- | :--- | :--- |
| **Framework** | Flutter (Material 3) & Dart (`^3.13.5`) | Cross-platform Android UI |
| **State Management** | `provider` (`^6.1.2`) | Reactive `ChangeNotifier` state (`ApartmentProvider`) |
| **Local Persistence** | `shared_preferences` (`^2.5.6`) | Offline-first JSON storage (`StorageService`) |
| **Cloud Sync & Auth** | `google_sign_in` (`^6.2.2`), `http` (`^1.2.2`) | Google OAuth & direct REST calls to Google Sheets API v4 & Drive API v3 |
| **Sharing & Calling** | `share_plus` (`^10.1.4`), `url_launcher` (`^6.3.1`) | WhatsApp/SMS report sharing & one-tap `tel:` dialing |
| **Formatting** | `intl` (`^0.20.2`) | `en_IN` INR currency formatting (`₹`) and date formatting |

---

## Project Architecture & Key Standards

```text
lib/
├── main.dart                         # Material 3 theme, rounded UI tokens, Provider root gate
├── models/                           # Immutable JSON-serializable data models
│   ├── app_settings.dart
│   ├── exigency_model.dart
│   ├── expense_model.dart
│   ├── flat_model.dart               # Includes per-month carry-forward occupancy logic
│   ├── important_contact.dart
│   └── maintenance_payment.dart
├── providers/
│   └── apartment_provider.dart       # Business logic, balance math, auto-sync & 5s viewer refresh
├── services/
│   ├── google_sheets_service.dart    # Sheets API v4 & Drive API v3 sync/restore/permissions
│   └── storage_service.dart          # SharedPreferences JSON persistence
├── screens/                          # Setup, Dashboard, Maintenance, Expenses, Exigency, Contacts, Settings
├── widgets/                          # BalanceCard, FloorGridWidget, FlatTileWidget, Sheets & Dialogs
└── utils/                            # CurrencyFormatter (en_IN) & PhoneHelper (tel: launcher)
```

### Key Standards Followed
- **Offline-First Persistence:** All mutations save immediately to `SharedPreferences` before triggering non-blocking background sync to Google Sheets.
- **Verbatim Sheets Storage (`valueInputOption=RAW`):** Writes `yyyy-MM` month keys, ISO dates, phone numbers, and JSON maps as raw text so Google Sheets does not auto-reformat them, with flexible date/month/amount normalization on restore.
- **Static Analysis & Code Quality:** Verified with `dart analyze` (zero warnings/errors) and built with `flutter build apk --release`.
- **Android Configuration:**
  - `applicationId`: `com.apartment.maintenance.v2`
  - `AndroidManifest.xml`: Includes `INTERNET` permission, `tel:` `<queries>` intent for Android 11+ dialing, and `aptmaint://join` deep-link intent filter.
  - **Google Cloud OAuth Setup:** Requires **Google Sheets API** and **Google Drive API** enabled with an Android OAuth 2.0 Client ID matching `com.apartment.maintenance.v2` and the signing keystore SHA-1.

---

## Releases
Pre-built Android APKs are available on the [GitHub Releases](https://github.com/oprasannakumar/apartment-maintenance-app/releases) page.
