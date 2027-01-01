import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:laci/main.dart';
import 'package:laci/product_image.dart';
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

  test('splits change into notes and coins', () {
    String notes(num amount) =>
        [for (final note in notesFor(amount)) '${note.count}x${note.value}']
            .join(' ');
    expect(notes(42500), '2x20000 1x2000 1x500');
    expect(notes(37499.5), '1x20000 1x10000 1x5000 1x2000 2x200');
    expect(notes(0), '');
  });

  test('finds a picture for a product name', () {
    String picture(String name) =>
        productPicture(name).split('/').last.split('.').first;
    expect(picture('Mi Goreng Rasa Ayam'), 'mi');
    expect(picture('MINYAK GORENG 1L'), 'toples');
    expect(picture('Kamiri bubuk'), 'paket');
    for (final name in [...pictureWords.keys, 'paket']) {
      expect(File('assets/produk/$name.webp').existsSync(), isTrue);
    }
  });

  testWidgets('shows, searches, and opens products', (tester) async {
    await tester.pumpWidget(LaciApp(queue: FakeShop().openQueue()));
    await tester.pumpAndSettle();

    expect(find.text('Kopi Arabika'), findsOneWidget);
    expect(find.text('sisa 1'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'teh');
    await tester.pump();
    expect(find.text('Kopi Arabika'), findsNothing);

    await tester.longPress(find.text('Teh Hijau'));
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
