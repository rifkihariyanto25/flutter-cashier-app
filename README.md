# Laci

A cashier app for small shops, built with Flutter. Products and sales are stored by a Laravel REST API, [laravel-product-api](https://github.com/rifkihariyanto25/laravel-product-api).

The app is in progress. A new design comes next.

## Features

- Product list with photo, price, and stock, with search by name
- Tap products to fill the cart, then change the quantities
- The total and the change are worked out, and a payment that is too low is refused
- A warning when the cart holds more than the counted stock
- Selling works without an internet connection, once the products have been loaded
- A report for today, the last 7 days, or dates you pick: revenue, number of sales, and the five best sellers
- A list of products with a stock of 5 or less
- The sales of that period, each of which can be cancelled; cancelling returns the stock
- Receipts sent through WhatsApp, with the name of the shop

### Selling without internet

Every sale is saved on the phone first and then sent to the server. Waiting sales are sent when the app opens or comes back to the front, and every 30 seconds while it is open. They are not sent while the app is closed.

- A sale keeps its own code, so sending it again never records it twice.
- A sale keeps the price and time at which it was made, even if the product changes before it is sent.
- Two phones can sell the last item at the same moment. Both sales are kept and the stock goes below zero, which shows that it has to be counted again.
- A sale that the server refuses stays on the phone with the reason.
- Uninstalling the app or clearing its data deletes sales that were not sent yet.

Without a connection, product photos and reports are not shown. Sales that wait on a phone are not in the report until they are sent. The report shows revenue, not profit, because cost prices are not recorded.

There is no login: anyone with the app and access to the server can record and cancel sales.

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

The default API address is `http://10.0.2.2:8000` on the Android emulator and `http://localhost:8000` elsewhere. On a physical phone, start the backend with `php artisan serve --host=0.0.0.0` and pass your computer's address:

```bash
flutter run --dart-define=API_URL=http://192.168.1.10:8000
```

Product photos need `php artisan storage:link` on the backend. In a web build, the browser may block photos because of CORS.

Run the tests with `flutter test`. GitHub Actions runs them on every push and builds an Android APK, which is attached to each run as `laci-apk`. That APK uses the emulator address, so to install it on a phone, build it yourself with the `API_URL` option above.

## API

The app uses `GET /api/product`, `GET /api/report`, `GET /api/sales`, `POST /api/sales`, and `POST /api/sales/{kode}/cancel`. They are described in the [backend README](https://github.com/rifkihariyanto25/laravel-product-api#sales-api).
