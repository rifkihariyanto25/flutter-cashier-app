# Laci

A cashier app for small shops, built with Flutter. Products and sales are stored by a Laravel REST API, [laravel-product-api](https://github.com/rifkihariyanto25/laravel-product-api).

The app is in progress. Selling without an internet connection comes next, followed by sales reports.

## Features

- Product list with photo, price, and stock, with search by name
- Tap products to fill the cart, then change the quantities
- The total and the change are worked out, and a payment that is too low is refused
- A warning when the cart holds more than the counted stock
- The latest 50 sales, each of which can be cancelled; cancelling returns the stock
- Sending a sale again after a lost connection never records it twice
- When a price changed in the meantime, the new total is shown before the sale is finished

There is no login: anyone with the app and access to the server can record and cancel sales.

## Tech Stack

- Flutter 3.50 or later (Dart 3.14)
- `material_ui`
- `http`

## Getting Started

Prerequisites: Flutter 3.50 or later, and a running [laravel-product-api](https://github.com/rifkihariyanto25/laravel-product-api).

```bash
git clone https://github.com/rifkihariyanto25/flutter-product-list.git
cd flutter-product-list
flutter pub get
flutter run
```

The default API address is `http://10.0.2.2:8000` on the Android emulator and `http://localhost:8000` elsewhere. On a physical phone, start the backend with `php artisan serve --host=0.0.0.0` and pass your computer's address:

```bash
flutter run --dart-define=API_URL=http://192.168.1.10:8000
```

Product photos need `php artisan storage:link` on the backend. In a web build, the browser may block photos because of CORS.

Run the tests with `flutter test`. GitHub Actions runs them on every push and builds an Android APK, which is attached to each run as `laci-apk`. That APK uses the emulator address, so to install it on a phone, build it yourself with the `API_URL` option above.

## API

The app uses `GET /api/product`, `GET /api/sales`, `POST /api/sales`, and `POST /api/sales/{kode}/cancel`. They are described in the [backend README](https://github.com/rifkihariyanto25/laravel-product-api#sales-api).
