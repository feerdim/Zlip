# Zlip

**Split the slip, in a zip.**

Zlip is a zero-auth, offline-first Flutter mobile app for splitting GrabFood group-order receipts in seconds. Pick 1 to 10 overlapping screenshots, review reconciled totals, assign owners, and share a crisp payment summary to WhatsApp.

## Features (v1.0.0 MVP)

- **Zero-auth & 100% local-first:** No accounts, no backend, no receipt uploads. All bills, participants, payment statuses, and settings stay in local SQLite.
- **On-device multi-screenshot OCR:** Extracts items, toppings, participant groups, fees, discounts, and totals from 1 to 10 GrabFood screenshots via `google_mlkit_text_recognition`.
- **Cross-screenshot deduplication:** Auto-orders pages and merges overlapping items using suffix-prefix sequence matching while preserving identical orders placed by different people.
- **Self-alias replacement:** Automatically replaces `"Kamu"` or `"You"` labels with your configured name from Settings.
- **Two-layer reconciliation:** Flags item subtotal mismatches and computed-total mismatches with a non-blocking soft warning, and blocks calculation only while unassigned items remain.
- **Exact proportional ceiling split:** Distributes all fees and discounts proportionally using integer arithmetic (`(pSubtotal * finalTotal + itemsSubtotal - 1) ~/ itemsSubtotal`) so rounding never causes floating-point drift or leaves the payer short.
- **Payment checklist & history:** Track who has paid with a live progress indicator persisted immediately to SQLite. Edit existing bills or delete them with confirmation.
- **Compact sharing:** Copy a clean plain-text summary to the clipboard or export a `@3x` PNG share card via the native share sheet. Shared outputs omit item details, payment status, and the bill total row to stay focused on what each person owes.

## Tech Stack

| Layer | Package / Technology |
| --- | --- |
| Framework | Flutter 3.50+ (`package:material_ui/material_ui.dart`) |
| State & Navigation | Built-in `ChangeNotifier`, `ListenableBuilder`, `Navigator` |
| Local Database | `sqflite` + `path` |
| On-Device OCR | `google_mlkit_text_recognition` |
| Image Picker | `image_picker` (up to 10 screenshots) |
| Share & Export | `RepaintBoundary` (`@3x` PNG) + `path_provider` + `share_plus` |
| Branding & Fonts | `flutter_svg` + bundled `Plus Jakarta Sans` & `Inter` fonts |
| Testing (dev only) | `sqflite_common_ffi` |

## Project Structure

```text
lib/
├── main.dart
├── core/
│   ├── theme/zlip_theme.dart          # Colors, typography (tabular-nums), spacing, radius
│   ├── utils/formatters.dart          # Rupiah & Indonesian date formatters
│   └── math/
│       ├── split_engine.dart          # Exact integer ceiling proportional split
│       └── reconciliation_engine.dart # 2-layer reconciliation & unassigned validation
├── data/
│   ├── models/                        # Bill, Participant, BillItem, BillAdjustment, ParsedReceipt
│   └── db/zlip_database.dart          # SQLite schema & CRUD
└── features/
    ├── ocr/                           # ML Kit wrapper, GrabFood parser, deduplicator
    ├── home/                          # Bill history & scan/manual entry dock
    ├── review/                        # Grouped receipt ledger & edit bottom sheets
    ├── split_result/                  # Split checklist, share card widget, share service
    └── settings/                      # Local alias name for "Kamu" / "You"
```

## Getting Started

### Prerequisites

- Flutter `3.50+` (Dart `3.14+`)
- Android SDK `36` with JDK `21` (`minSdk = 24`)

### Setup & Verification

```bash
flutter pub get
flutter analyze
flutter test
flutter run
```

## Building a Signed Android Release APK

Create `android/app/upload-keystore.jks` with `keytool`, then add `android/key.properties` (both are gitignored):

```properties
storePassword=YOUR_STORE_PASSWORD
keyPassword=YOUR_KEY_PASSWORD
keyAlias=zlip-release
storeFile=upload-keystore.jks
```

Build per-ABI release APKs:

```bash
flutter build apk --release --split-per-abi
```

Output APKs are written to `build/app/outputs/flutter-apk/`. If `android/key.properties` is not present, the release build falls back to debug signing so fresh clones still compile.
