import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sqflite/sqflite.dart';
import 'package:meshop/data/local_repository.dart';
import 'package:meshop/domain/models.dart';
import 'package:meshop/presentation/account.dart';
import 'package:meshop/presentation/catalog.dart';
import 'package:meshop/presentation/cart_checkout.dart';
import 'package:meshop/state/shop_controller.dart';

class MemoryRepository implements LocalRepository {
  @override
  ShopState current;
  MemoryRepository(this.current);
  @override
  Future<T> transact<T>(T Function(ShopState) action) async {
    final next = current.clone();
    final value = action(next);
    current = next;
    return value;
  }

  @override
  Future<void> reset() async {
    current = await loadSeed();
  }

  @override
  Future<void> initialize() async {}
  @override
  Database get db => throw UnimplementedError();
  @override
  Future<ShopState> Function() get seed => loadSeed;
}

Finder byId(String id) => find.byWidgetPredicate(
  (w) => w is Semantics && w.properties.identifier == id,
);
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late ShopState seed;
  setUp(() async {
    seed = await loadSeed();
    seed.sessionId = 'demo-user';
  });
  Future<void> mount(
    WidgetTester tester,
    Widget page, {
    double scale = 1.3,
    double keyboard = 0,
  }) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          repositoryProvider.overrideWithValue(MemoryRepository(seed)),
        ],
        child: MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: TextScaler.linear(scale),
              viewInsets: EdgeInsets.only(bottom: keyboard),
            ),
            child: child!,
          ),
          home: page,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('detail produk dan varian tetap dapat digunakan pada lebar 320', (
    tester,
  ) async {
    await mount(tester, const ProductPage('demo-bag'));
    await tester.scrollUntilVisible(
      byId('product_demo-bag_variant_sand'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(byId('product_demo-bag_variant_sand'));
    await tester.pumpAndSettle();
    await tester.tap(byId('product_demo-bag_variant_sand'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      byId('product_demo-bag_add_cart_button'),
      180,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(byId('product_demo-bag_add_cart_button'));
    await tester.pumpAndSettle();
    await tester.tap(byId('product_demo-bag_add_cart_button'));
    await tester.pumpAndSettle();
    expect(find.text('Ditambahkan ke keranjang.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets('beranda tetap utuh pada layar kecil dan teks diperbesar', (
    tester,
  ) async {
    await mount(tester, const Scaffold(body: CatalogPage(home: true)));
    expect(tester.takeException(), isNull);
    await tester.scrollUntilVisible(
      byId('catalog_filter_button'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(byId('catalog_filter_button'));
    await tester.pumpAndSettle();
    await tester.tap(byId('catalog_filter_button'));
    await tester.pumpAndSettle();
    expect(byId('filter_apply_button'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets('form alamat dapat digulir saat keyboard tampil', (tester) async {
    await mount(tester, const AddressEditor(), keyboard: 220, scale: 1);
    await tester.scrollUntilVisible(
      byId('address_detail_input'),
      150,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.enterText(
      find.descendant(
        of: byId('address_detail_input'),
        matching: find.byType(TextField),
      ),
      'Jalan Latihan 1',
    );
    await tester.scrollUntilVisible(
      byId('address_save_button'),
      100,
      scrollable: find.byType(Scrollable).first,
    );
    expect(byId('address_save_button'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets('checkout banyak toko dapat digulir pada layar kecil', (
    tester,
  ) async {
    seed.user!.addresses.add(
      Address(
        id: 'address-test',
        recipient: 'Demo',
        phone: '081234567890',
        city: 'Jakarta',
        postalCode: '12345',
        detail: 'Jalan Demo 123',
      ),
    );
    seed.user!.primaryAddress = 'address-test';
    seed.cart.addAll([
      CartLine('demo-bag', 'sand', 2),
      CartLine('demo-audio', null, 1),
    ]);
    await mount(tester, const CheckoutPage(), scale: 1.2);
    await tester.scrollUntilVisible(
      byId('checkout_submit_button'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(byId('checkout_submit_button'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
