import 'package:flutter_test/flutter_test.dart';
import 'package:laci/main.dart';
import 'package:laci/sale.dart';
import 'package:laci/server.dart';
import 'package:laci/shop_api.dart';
import 'package:material_ui/material_ui.dart';

import 'fake_shop.dart';

void main() {
  test('completes the address that was typed', () {
    expect(serverAddress(' toko.contoh.com/ '), 'https://toko.contoh.com');
    expect(serverAddress('192.168.1.10:8000'), 'http://192.168.1.10:8000');
    expect(serverAddress('http://toko.test/laci'), 'http://toko.test/laci');
    expect(serverAddress(''), isNull);
    expect(serverAddress('ftp://toko.test'), isNull);
    expect(serverAddress('https://a:b@toko.test'), isNull);
  });

  test('a wrong password keeps the sale on the device', () async {
    final shop = FakeShop()..password = 'rahasia';
    await expectLater(
      shop.api.fetchProducts(),
      throwsA(
        isA<ApiException>()
            .having((e) => e.message, 'message', 'Kata sandi toko salah.')
            .having((e) => e.rejected, 'rejected', isFalse),
      ),
    );
    final queue = await shop.openQueue();
    await queue.add(
      Sale(
        code: newSaleCode(),
        total: 2000,
        paid: 2000,
        time: DateTime(2027),
        cancelled: false,
        items: const [SaleItem(name: 'Kopi', price: 2000, quantity: 1)],
      ),
    );
    await queue.send();
    expect((queue.waiting, queue.rejected), (1, 0));
  });

  testWidgets('asks for the server, tries it, and remembers it', (
    tester,
  ) async {
    final shop = FakeShop()..password = 'rahasia';
    await tester.pumpWidget(LaciApp(queue: shop.openQueue()));
    await tester.pumpAndSettle();
    expect(find.text('Kata sandi toko salah.'), findsOneWidget);

    await tester.tap(find.text('Atur server'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'toko.contoh.com');
    await tester.enterText(find.byType(TextField).last, 'keliru');
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();
    expect(find.text('Server toko'), findsOneWidget);

    await tester.enterText(find.byType(TextField).last, 'rahasia');
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();
    expect(find.text('Kopi Arabika'), findsOneWidget);

    final api = shop.api;
    await loadServer(api);
    expect(api.baseUrl, 'https://toko.contoh.com');
    expect(api.password, 'rahasia');
  });
}
