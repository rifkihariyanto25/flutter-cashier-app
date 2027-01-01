# Laci

A cashier app for small shops, built with Flutter. Products and sales are stored by a Laravel REST API, [laravel-product-api](https://github.com/rifkihariyanto25/laravel-product-api).

Get the Android APK from the [releases](https://github.com/rifkihariyanto25/flutter-product-list/releases). After installing it, tap **Atur server** and enter the address and password of your server, which you can set up with the [hosting guide](https://github.com/rifkihariyanto25/laravel-product-api/blob/main/docs/hosting.md) (in Indonesian).

| Cashier | Payment | Receipt | Report | Dark mode |
| --- | --- | --- | --- | --- |
| ![Products with the cart below](docs/screenshots/kasir.png) | ![Total, keypad, and change](docs/screenshots/bayar.png) | ![Change split into notes and coins](docs/screenshots/struk.png) | ![Revenue, best sellers, and low stock](docs/screenshots/laporan.png) | ![Products in dark mode](docs/screenshots/kasir-gelap.png) |

## Features

- Products as colored tiles with your own photo, or a drawing chosen from the product name, with search by name
- Tap a product to add one, hold it to see the details
- A keypad for the money received, with the likely amounts as shortcuts
- The change is split into the notes and coins to hand over
- The total and the change are worked out, and a payment that is too low is refused
- A warning when the cart holds more than the counted stock
- Selling works without an internet connection, once the products have been loaded
- A report for today, the last 7 days, or dates you pick: revenue, number of sales, and the five best sellers
- A list of products with a stock of 5 or less
- The sales of that period, each of which can be cancelled; cancelling returns the stock
- Receipts sent through WhatsApp, with the name of the shop
- Light and dark mode, following the phone, and room for large text

### Selling without internet

Every sale is saved on the phone first and then sent to the server. Waiting sales are sent when the app opens or comes back to the front, and every 30 seconds while it is open. They are not sent while the app is closed.

- A sale keeps its own code, so sending it again never records it twice.
- A sale keeps the price and time at which it was made, even if the product changes before it is sent.
- Two phones can sell the last item at the same moment. Both sales are kept and the stock goes below zero, which shows that it has to be counted again.
- A sale that the server refuses stays on the phone with the reason.
- Uninstalling the app or clearing its data deletes sales that were not sent yet.

Without a connection, product photos and reports are not shown. Sales that wait on a phone are not in the report until they are sent. The report shows revenue, not profit, because cost prices are not recorded.

There are no user accounts. The server can require one shop password, which the app sends with every request. It is stored on the phone without extra encryption.

## Tech Stack

- Flutter 3.50 or later (Dart 3.14)
- `material_ui`
- `http`
- `shared_preferences`
- `url_launcher`

## Getting Started

Prerequisites: Flutter 3.50 or later, and a running [laravel-product-api](https://github.com/rifkihariyanto25/laravel-product-api).

```bash
git clone https://github.com/rifkihariyanto25/flutter-product-list.git
cd flutter-product-list
flutter pub get
flutter run
```

In a debug build, the default API address is `http://10.0.2.2:8000` on the Android emulator and `http://localhost:8000` elsewhere. A release build has none. To change it, open the report and tap the cloud button, or pass `--dart-define=API_URL=...` when building. For a physical phone, start the backend with `php artisan serve --host=0.0.0.0` and enter your computer's address, for example `192.168.1.10:8000`.

Product photos need `php artisan storage:link` on the backend. In a web build, the browser may block photos because of CORS.

Run the tests with `flutter test`. GitHub Actions runs them on every push and builds an Android APK, which is attached to each run as `laci-apk`.

### Publishing a release

Run the Release workflow from the Actions tab. It builds the APK and publishes it with `docs/release-notes.md`.

Android only installs an update that is signed with the same key as the installed app. Create that key once, before the first release:

```bash
keytool -genkeypair -keystore laci.jks -alias laci -keyalg RSA -keysize 2048 -validity 10000
base64 -w0 laci.jks > laci.txt   # on macOS: base64 -i laci.jks -o laci.txt
```

Then add two repository secrets under Settings > Secrets and variables > Actions: `KEYSTORE_BASE64` with the contents of `laci.txt`, and `KEYSTORE_PASSWORD` with the password you chose. Keep a copy of `laci.jks` somewhere safe, and never commit it. Without these secrets the workflow signs with a temporary key and says so in the release notes.

## API

The app uses `GET /api/product`, `GET /api/report`, `GET /api/sales`, `POST /api/sales`, and `POST /api/sales/{kode}/cancel`. They are described in the [backend README](https://github.com/rifkihariyanto25/laravel-product-api#sales-api).

## Credits

- Product drawings: [Fluent Emoji](https://github.com/microsoft/fluentui-emoji) by Microsoft, MIT License
- Typeface: [Bricolage Grotesque](https://github.com/ateliertriay/bricolage) by Atelier Triay, SIL Open Font License

Both licenses are included next to the files in `assets`.
