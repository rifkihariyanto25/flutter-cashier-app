import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:laci/main.dart';
import 'package:laci/rupiah.dart';
import 'package:laci/sale_queue.dart';
import 'package:laci/shop_api.dart';
import 'package:material_ui/material_ui.dart';

import 'fake_shop.dart';

void main() {
  test('formats rupiah', () {
    expect(formatRupiah(500), 'Rp500');
    expect(formatRupiah(75000), 'Rp75.000');
    expect(formatRupiah(12500.5), 'Rp12.500,50');
  });

  test('adds separators while typing', () {
    String type(String text) => const ThousandsFormatter()
        .formatEditUpdate(TextEditingValue.empty, TextEditingValue(text: text))
        .text;
    expect(type('50000'), '50.000');
    expect(type('50.0001'), '500.001');
    expect(type('abc'), '');
  });

  testWidgets('shows, searches, and opens products', (tester) async {
    await tester.pumpWidget(LaciApp(queue: FakeShop().openQueue()));
    await tester.pumpAndSettle();

    expect(find.text('Kopi Arabika'), findsOneWidget);
    expect(find.text('Rp75.000, stok 1, menipis'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'teh');
    await tester.pump();
    expect(find.text('Kopi Arabika'), findsNothing);

    await tester.tap(find.byTooltip('Lihat detail Teh Hijau'));
    await tester.pumpAndSettle();
    expect(find.text('Tidak ada deskripsi.'), findsOneWidget);
  });

  testWidgets('offers a retry when the server fails', (tester) async {
    final api = ShopApi(
      baseUrl: 'http://test',
      client: MockClient((_) async => http.Response('{}', 500)),
    );
    await tester.pumpWidget(LaciApp(queue: SaleQueue.open(api)));
    await tester.pumpAndSettle();

    expect(find.text('Server mengembalikan kode 500.'), findsOneWidget);
    expect(find.text('Coba lagi'), findsOneWidget);
  });
}
