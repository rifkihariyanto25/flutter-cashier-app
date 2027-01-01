import 'package:material_ui/material_ui.dart';

import 'cashier_page.dart';
import 'shop_api.dart';

void main() => runApp(LaciApp(api: ShopApi()));

class LaciApp extends StatelessWidget {
  const LaciApp({super.key, required this.api});

  final ShopApi api;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Laci',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(colorSchemeSeed: Colors.teal),
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: const [Locale('id')],
      home: CashierPage(api: api),
    );
  }
}
