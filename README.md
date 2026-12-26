# Bonbox — receipts and warranties for iOS

Bonbox is a SwiftUI app that keeps your receipts and knows when a warranty ends. Scan the receipt after shopping; when something breaks, the receipt, the right contact and a complaint letter are ready. It is localized in English, German and Italian and uses the same setup as [Timaro](https://github.com/jerryMittich/time-clock).

## Features

- **Introduction**: at the first start you choose the language, then four pages explain the app. The language can be changed later in the settings and also applies to widgets and reminders.
- **Scan**: Apple's document camera, photos, or PDF invoices. Shop, date and products are read on the device (Vision) and only suggested; empty fields are filled, typed ones are left alone.
- **Several products per receipt**: each gets its own entry and shares the picture.
- **Two periods**: legal warranty (seller, 2 years by default) and voluntary guarantee (usually the manufacturer), each with its remaining time.
- **Repair rule**: a repair under the legal warranty extends it once by 12 months for purchases from 31 July 2026 (Directive (EU) 2024/1799).
- **Reminders**: local notifications 14, 30, 60 or 90 days before the end, and again 3 days before.
- **Something broken?**: who is responsible, what you have to prove, and a letter that can be sent with the receipt attached.
- **Widgets**: Home Screen (small, medium) and Lock Screen with what ends next.
- **Search, filter and CSV export.**
- **Private**: data stays on the device (SwiftData and JPEG files). There is no account and no server.

## Project layout

```
project.yml            XcodeGen spec (generates Bonbox.xcodeproj)
Bonbox/Models          SwiftData model (Purchase) and settings
Bonbox/Services        Receipt reading, pictures, reminders, claims, export
Bonbox/Views           SwiftUI screens
BonboxWidget           WidgetKit extension
Shared                 Warranty rules, formatting and strings used by app and widget
BonboxTests            Unit tests
```

Screens and services work with `PurchaseInfo`, a value copy of the SwiftData model. All changes go through `Library`, which also updates reminders and widgets.

## Build

Requirements: Xcode 26 or later, iOS 17 or later.

```sh
brew install xcodegen
xcodegen generate
open Bonbox.xcodeproj
```

Every push builds the app and runs the tests on GitHub Actions. In code, write texts as SwiftUI literals or with `L("…")`, never `String(localized:)`, so they follow the chosen language. New texts need an entry in all three `Shared/*.lproj` tables; `.github/scripts/check_strings.py` reports missing ones.

TestFlight without a Mac (in German): [docs/TESTFLIGHT.md](docs/TESTFLIGHT.md). Store texts and checklist (in German): [docs/APP_STORE.md](docs/APP_STORE.md).
