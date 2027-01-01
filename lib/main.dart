import 'package:material_ui/material_ui.dart';

import 'cashier_page.dart';
import 'sale_queue.dart';
import 'server.dart';
import 'shop_api.dart';
import 'theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(LaciApp(queue: _openQueue()));
}

Future<SaleQueue> _openQueue() async {
  final api = ShopApi();
  await loadServer(api);
  return SaleQueue.open(api);
}

class LaciApp extends StatelessWidget {
  const LaciApp({super.key, required this.queue});

  final Future<SaleQueue> queue;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Laci',
      debugShowCheckedModeBanner: false,
      theme: laciTheme(Brightness.light),
      darkTheme: laciTheme(Brightness.dark),
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: const [Locale('id')],
      home: FutureBuilder(
        future: queue,
        builder: (context, snapshot) {
          if (snapshot.data case final queue?) return CashierPage(queue: queue);
          return Scaffold(
            body: Center(
              child: snapshot.hasError
                  ? const Padding(
                      padding: EdgeInsets.all(24),
                      child: Text(
                        'Transaksi yang tersimpan di HP ini tidak bisa dibaca. '
                        'Datanya tidak dihapus. Tutup aplikasi, lalu buka lagi.',
                        textAlign: TextAlign.center,
                      ),
                    )
                  : const CircularProgressIndicator(),
            ),
          );
        },
      ),
    );
  }
}
