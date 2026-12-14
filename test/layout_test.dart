import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sqflite/sqflite.dart';
import 'package:meshop/data/local_repository.dart';
import 'package:meshop/domain/models.dart';
import 'package:meshop/presentation/account.dart';
import 'package:meshop/presentation/activity.dart';
import 'package:meshop/presentation/catalog.dart';
import 'package:meshop/presentation/cart_checkout.dart';
import 'package:meshop/presentation/common.dart';
import 'package:meshop/presentation/shell.dart';
import 'package:meshop/presentation/test_lab.dart';
import 'package:meshop/state/shop_controller.dart';

import 'support/demo_seed.dart';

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
    current = await loadDemoSeed();
  }

  @override
  Future<void> initialize() async {}
  @override
  Database get db => throw UnimplementedError();
  @override
  Future<ShopState> Function() get seed => loadDemoSeed;
}

Finder byId(String id) => find.byWidgetPredicate(
  (w) => w is Semantics && w.properties.identifier == id,
);

Future<void> reveal(
  WidgetTester tester,
  Finder control, {
  double delta = 160,
}) async {
  await tester.scrollUntilVisible(
    control,
    delta,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.ensureVisible(control);
  await tester.pumpAndSettle();
  expect(control.hitTestable(), findsOneWidget);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late ShopState catalogSeed;
  late ShopState seed;
  setUpAll(() async {
    catalogSeed = await loadSeed();
  });
  setUp(() async {
    seed = await loadDemoSeed();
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

  testWidgets('etalase toko membatasi pencarian dan membuka foto produk', (
    tester,
  ) async {
    seed = catalogSeed.clone();
    await mount(tester, const StorePage('7k'));
    final search = find.descendant(
      of: byId('store_search_input'),
      matching: find.byType(TextField),
    );
    expect(find.text('7 Kilo'), findsOneWidget);
    expect(find.text('3 produk'), findsOneWidget);

    await tester.enterText(search, 'Duneworm');
    await tester.pumpAndSettle();
    expect(find.text('0 produk'), findsOneWidget);
    final empty = find.text('Produk tidak ditemukan');
    await reveal(tester, empty);
    await reveal(tester, byId('store_clear_search_button'), delta: -160);
    await tester.tap(byId('store_clear_search_button'));
    await tester.pumpAndSettle();
    expect(find.text('3 produk'), findsOneWidget);

    await tester.enterText(search, '  striped KAOS  ');
    await tester.pumpAndSettle();
    expect(find.text('1 produk'), findsOneWidget);
    final card = byId('store_product_stk_button');
    await reveal(tester, card);
    final photo = find.descendant(
      of: card,
      matching: find.byType(ProductImage),
    );
    expect(
      tester.widget<ProductImage>(photo).path,
      seed.product('stk').images.first,
    );
    await tester.tap(photo);
    await tester.pumpAndSettle();
    expect(find.byType(ProductPage), findsOneWidget);
    expect(tester.widget<ProductPage>(find.byType(ProductPage)).id, 'stk');
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(
      tester.widget<TextField>(search).controller!.text,
      '  striped KAOS  ',
    );
  });

  testWidgets('etalase toko dapat diurutkan berdasarkan harga', (tester) async {
    seed = catalogSeed.clone();
    await mount(tester, const StorePage('7k'));
    final sort = find.descendant(
      of: byId('store_sort_input'),
      matching: find.byType(DropdownButton<String>),
    );
    Future<String> firstProductAfterSelecting(String label) async {
      await tester.tap(sort);
      await tester.pumpAndSettle();
      await tester.tap(find.text(label).last);
      await tester.pumpAndSettle();
      final cards = tester.widgetList<ProductCard>(find.byType(ProductCard));
      return cards.first.product.id;
    }

    expect(await firstProductAfterSelecting('Harga tertinggi'), 'sgb');
    expect(await firstProductAfterSelecting('Harga terendah'), 'stk');
  });

  testWidgets(
    'panah galeri mengganti foto dan mengikuti posisi setelah digeser',
    (tester) async {
      await mount(tester, const ProductPage('demo-bag'));
      final photos = find.byType(PageView);
      final controller = tester.widget<PageView>(photos).controller!;
      final previous = find.descendant(
        of: byId('product_gallery_previous'),
        matching: find.byType(IconButton),
      );
      final next = find.descendant(
        of: byId('product_gallery_next'),
        matching: find.byType(IconButton),
      );

      expect(tester.widget<IconButton>(previous).onPressed, isNull);
      await tester.tap(next);
      await tester.pumpAndSettle();
      expect(controller.page, 1);
      expect(find.text('Foto 2 dari 2'), findsOneWidget);
      expect(tester.widget<IconButton>(next).onPressed, isNull);

      await tester.tap(previous);
      await tester.pumpAndSettle();
      expect(controller.page, 0);
      await tester.drag(photos, const Offset(-250, 0));
      await tester.pumpAndSettle();
      expect(controller.page, 1);
      expect(find.text('Foto 2 dari 2'), findsOneWidget);

      await tester.tap(previous);
      await tester.pumpAndSettle();
      expect(controller.page, 0);
      expect(find.text('Foto 1 dari 2'), findsOneWidget);
    },
  );

  testWidgets('aksi detail produk tetap terlihat saat digulir pada lebar 320', (
    tester,
  ) async {
    await mount(tester, const ProductPage('demo-bag'));
    const priceRange = 'Rp89.000-Rp99.000';
    final actions = [
      byId('product_demo-bag_add_cart_button'),
      byId('product_demo-bag_buy_now_button'),
      byId('product_demo-bag_wishlist_button'),
    ];
    final initialPositions = [
      for (final action in actions) tester.getRect(action),
    ];
    for (final action in actions) {
      expect(action.hitTestable(), findsOneWidget);
    }
    final variant = byId('product_demo-bag_variant_sand');
    final quantity = byId('product_demo-bag_quantity');
    final confirm = byId('product_demo-bag_purchase_confirm_button');
    expect(variant, findsNothing);
    expect(quantity, findsNothing);
    final price = byId('product_demo-bag_price');
    await tester.scrollUntilVisible(
      price,
      140,
      scrollable: find.byType(Scrollable).first,
    );
    expect(
      tester
          .widget<Text>(find.descendant(of: price, matching: find.byType(Text)))
          .data,
      priceRange,
    );
    await tester.scrollUntilVisible(
      find.text('Ulasan (0)'),
      180,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    expect(find.text('Ulasan (0)').hitTestable(), findsOneWidget);
    expect([
      for (final action in actions) tester.getRect(action),
    ], initialPositions);
    for (final action in actions) {
      expect(action.hitTestable(), findsOneWidget);
    }
    await tester.tap(actions[2]);
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.favorite), findsOneWidget);
    expect(find.byTooltip('Hapus dari wishlist'), findsOneWidget);
    await tester.tap(actions[2]);
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.favorite_border), findsOneWidget);
    await tester.tap(actions.first);
    await tester.pumpAndSettle();
    final sheet = find.byType(BottomSheet);
    expect(
      find.descendant(of: sheet, matching: find.text(priceRange)),
      findsOneWidget,
    );
    await tester.tap(confirm);
    await tester.pumpAndSettle();
    expect(find.text('Pilih varian produk terlebih dahulu.'), findsOneWidget);
    await tester.tap(variant);
    await tester.pumpAndSettle();
    expect(
      find.descendant(of: sheet, matching: find.text('Rp89.000')),
      findsOneWidget,
    );
    await tester.tap(byId('product_demo-bag_quantity_increase'));
    await tester.pumpAndSettle();
    await tester.tap(confirm);
    await tester.pumpAndSettle();
    expect(find.text('Ditambahkan ke keranjang.'), findsOneWidget);
    expect(variant, findsNothing);
    final container = ProviderScope.containerOf(
      tester.element(find.byType(ProductPage)),
    );
    expect(container.read(shopProvider).cart.single.quantity, 2);
    await tester.tap(actions[1]);
    await tester.pumpAndSettle();
    await tester.tap(variant);
    await tester.pumpAndSettle();
    await tester.tap(confirm);
    await tester.pumpAndSettle();
    expect(find.text('Checkout'), findsOneWidget);
    final line = container.read(shopProvider).cart.single;
    expect(line.variantId, 'sand');
    expect(line.quantity, 1);
    expect(tester.takeException(), isNull);
  });
  testWidgets('mengetuk akun uji mengisi form tanpa langsung login', (
    tester,
  ) async {
    seed.sessionId = null;
    await mount(tester, const LoginPage(), scale: 1);
    final container = ProviderScope.containerOf(
      tester.element(find.byType(LoginPage)),
    );
    TextEditingController input(String id) => tester
        .widget<TextFormField>(
          find.descendant(of: byId(id), matching: find.byType(TextFormField)),
        )
        .controller!;

    for (final (id, email) in const [
      ('demo-user', 'normal@meshop.id'),
      ('demo-vip', 'vipnormal@meshop.id'),
      ('demo-blocked', 'blocked@meshop.id'),
    ]) {
      final account = byId('login_${id}_button');
      await tester.scrollUntilVisible(
        account,
        120,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(account);
      await tester.pumpAndSettle();
      expect(input('login_email_input').text, email);
      expect(input('login_password_input').text, 'pass1234');
      expect(container.read(shopProvider).sessionId, isNull);
    }

    final submit = byId('login_submit_button');
    await tester.ensureVisible(submit);
    await tester.pumpAndSettle();
    await tester.tap(submit);
    await tester.pumpAndSettle();
    expect(find.text('Akun ini diblokir.'), findsOneWidget);

    final normal = byId('login_demo-user_button');
    await tester.ensureVisible(normal);
    await tester.pumpAndSettle();
    await tester.tap(normal);
    await tester.pumpAndSettle();
    expect(find.text('Akun ini diblokir.'), findsNothing);
    expect(input('login_email_input').text, 'normal@meshop.id');
  });

  testWidgets('beranda tetap utuh pada layar kecil dan teks diperbesar', (
    tester,
  ) async {
    await mount(tester, const Scaffold(body: CatalogPage(home: true)));
    expect(find.bySemanticsLabel(appName), findsOneWidget);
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
  testWidgets(
    'produk katalog pengguna dengan nama/varian panjang pada layar kecil',
    (tester) async {
      seed = catalogSeed.clone();
      seed.sessionId = 'demo-user';
      final product = seed.products.firstWhere(
        (p) => p.variants.any((v) => v.stock > 0),
      );
      final variant = product.variants.firstWhere((v) => v.stock > 0);
      await mount(tester, ProductPage(product.id));
      await tester.tap(byId('product_${product.id}_add_cart_button'));
      await tester.pumpAndSettle();
      final option = byId('product_${product.id}_variant_${variant.id}');
      await tester.ensureVisible(option);
      await tester.pumpAndSettle();
      await tester.tap(option);
      await tester.pumpAndSettle();
      await tester.tap(byId('product_${product.id}_purchase_confirm_button'));
      await tester.pumpAndSettle();
      expect(find.text('Ditambahkan ke keranjang.'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'Beli sekarang menyimpan jumlah produk tanpa varian selama login',
    (tester) async {
      seed.sessionId = null;
      seed.product('demo-audio').baseStock = 2;
      await mount(tester, const ProductPage('demo-audio'));
      await tester.tap(byId('product_demo-audio_buy_now_button'));
      await tester.pumpAndSettle();
      expect(find.text('Pilih varian'), findsNothing);
      await tester.tap(byId('product_demo-audio_quantity_increase'));
      await tester.pumpAndSettle();
      await tester.tap(byId('product_demo-audio_quantity_increase'));
      await tester.pumpAndSettle();
      expect(find.text('Jumlah melebihi stok.'), findsOneWidget);
      final confirm = byId('product_demo-audio_purchase_confirm_button');
      await tester.tap(confirm);
      await tester.pumpAndSettle();
      expect(find.byType(LoginPage), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: byId('product_demo-audio_quantity'),
          matching: find.text('2'),
        ),
        findsOneWidget,
      );
      await tester.tap(confirm);
      await tester.pumpAndSettle();
      final email = find.descendant(
        of: byId('login_email_input'),
        matching: find.byType(TextFormField),
      );
      final password = find.descendant(
        of: byId('login_password_input'),
        matching: find.byType(TextFormField),
      );
      await tester.enterText(email, 'normal@meshop.id');
      await tester.enterText(password, 'pass1234');
      await tester.tap(byId('login_submit_button'));
      await tester.pumpAndSettle();
      expect(find.text('Checkout'), findsOneWidget);
      final container = ProviderScope.containerOf(
        tester.element(find.byType(CheckoutPage)),
      );
      final line = container.read(shopProvider).cart.single;
      expect(line.variantId, isNull);
      expect(line.quantity, 2);
    },
  );
  testWidgets(
    'Aktivitas menghitung per pengiriman dan menampilkan wishlist akun',
    (tester) async {
      seed.user!.wishlist.add('demo-bag');
      seed.users.firstWhere((user) => user.isVip).wishlist.add('demo-audio');
      seed.cart.add(CartLine('demo-audio', null, 3));
      seed.cart.add(CartLine('demo-cup', 'cream', 1));
      await mount(tester, const ShopShell());
      final container = ProviderScope.containerOf(
        tester.element(find.byType(ShopShell)),
      );
      final shop = container.read(shopProvider.notifier);
      await shop.saveAddress(
        Address(
          id: '',
          recipient: 'Demo',
          phone: '081234567890',
          city: 'Jakarta',
          postalCode: '12345',
          detail: 'Jalan Demo 123',
        ),
      );
      final ids = await shop.checkout(
        requestId: 'activity-order',
        addressId: container.read(shopProvider).user!.primaryAddress!,
        shipping: 'regular',
        voucher: '',
        method: PaymentMethod.balance,
        notes: {},
      );
      await shop.transition(ids.single, Fulfillment.dispatching);
      await shop.transition(ids.single, Fulfillment.shipped);
      await shop.transition(ids.single, Fulfillment.delivered);
      await tester.pumpAndSettle();

      expect(byId('nav_categories'), findsNothing);
      await tester.tap(byId('nav_activity'));
      await tester.pumpAndSettle();
      for (final group in ['unpaid', 'packing', 'shipping', 'completed']) {
        expect(byId('activity_orders_${group}_button'), findsOneWidget);
      }
      expect(find.text('Belum bayar (0)'), findsOneWidget);
      expect(find.text('Dikemas (0)'), findsOneWidget);
      expect(find.text('Dikirim (1)'), findsOneWidget);
      expect(find.text('Selesai (0)'), findsOneWidget);
      expect(container.read(shopProvider).wishlistProducts.map((p) => p.id), [
        'demo-bag',
      ]);
      await tester.scrollUntilVisible(
        byId('wishlist_demo-bag_item'),
        140,
        scrollable: find.descendant(
          of: find.byType(ActivityPage),
          matching: find.byType(Scrollable),
        ),
      );
      await tester.pumpAndSettle();
      final wishlistItem = byId('wishlist_demo-bag_item');
      final bag = seed.product('demo-bag');
      expect(wishlistItem, findsOneWidget);
      final wishlistImage = tester.widget<ProductImage>(
        find.descendant(of: wishlistItem, matching: find.byType(ProductImage)),
      );
      expect(wishlistImage.path, bag.images.first);
      final wishlistName = tester.widget<Text>(
        find.descendant(of: wishlistItem, matching: find.text(bag.name)),
      );
      expect(wishlistName.maxLines, 1);
      expect(wishlistName.overflow, TextOverflow.ellipsis);
      expect(byId('wishlist_demo-audio_item'), findsNothing);

      final order = byId('order_${ids.single}_card');
      await tester.tap(byId('activity_orders_packing_button'));
      await tester.pumpAndSettle();
      expect(order, findsNothing);
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.tap(byId('activity_orders_shipping_button'));
      await tester.pumpAndSettle();
      expect(
        find.descendant(of: order, matching: find.text('Sampai')),
        findsOneWidget,
      );
      await tester.tap(order);
      await tester.pumpAndSettle();
      final returnButton = byId('order_${ids.single}_return_button');
      await reveal(tester, returnButton);
      await tester.tap(returnButton);
      await tester.pumpAndSettle();
      final submitReturn = byId('return_submit_button');
      final submitButton = find.descendant(
        of: submitReturn,
        matching: find.byType(FilledButton),
      );
      expect(tester.widget<FilledButton>(submitButton).onPressed, isNull);
      expect(byId('return_reason_missing_option'), findsOneWidget);
      await tester.tap(byId('return_reason_damaged_option'));
      await tester.pumpAndSettle();
      await tester.tap(submitReturn);
      await tester.pumpAndSettle();
      expect(
        container.read(shopProvider).orders.single.returnReason,
        ReturnReason.damaged,
      );
      expect(
        container.read(shopProvider).orders.single.status,
        Fulfillment.returnRequested,
      );
      await tester.pump(const Duration(seconds: 3));
      final lab = byId('order_${ids.single}_lab_button');
      await reveal(tester, lab);
      await tester.tap(lab);
      await tester.pumpAndSettle();
      final approve = byId('lab_order_transition_button');
      await reveal(tester, approve);
      await tester.tap(approve);
      await tester.pumpAndSettle();
      expect(
        container.read(shopProvider).orders.single.status,
        Fulfillment.returned,
      );
      expect(container.read(shopProvider).user!.balance, 10000000);
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('Dikirim (0)'), findsOneWidget);
      await tester.tap(byId('wishlist_demo-bag_remove_button'));
      await tester.pumpAndSettle();
      expect(find.text('Belum ada produk di wishlist.'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'keranjang di Beranda tetap bisa dibuka saat katalog gagal dimuat',
    (tester) async {
      seed.cart.add(CartLine('demo-bag', 'sand', 2));
      seed.lab.errorOperation = 'catalog';
      await mount(tester, const ShopShell());
      expect(find.text('Katalog belum termuat'), findsOneWidget);
      expect(byId('catalog_refresh_button'), findsNothing);
      final bar = tester.widget<NavigationBar>(find.byType(NavigationBar));
      expect(
        bar.destinations.cast<NavigationDestination>().map(
          (item) => item.label,
        ),
        ['Beranda', 'Aktivitas', 'Test Lab', 'Akun'],
      );

      final cart = byId('nav_cart');
      expect(
        find.descendant(of: cart, matching: find.text('2')),
        findsOneWidget,
      );
      await tester.tap(cart);
      await tester.pumpAndSettle();
      expect(find.text('Keranjang belanja'), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.tap(byId('catalog_retry_button'));
      await tester.pumpAndSettle();
      expect(byId('nav_cart'), findsOneWidget);
      await tester.tap(byId('nav_test_lab'));
      await tester.pumpAndSettle();
      expect(byId('lab_order_section'), findsOneWidget);
    },
  );

  testWidgets(
    'pemilih voucher menonaktifkan voucher tidak layak dan menerapkan pilihan',
    (tester) async {
      seed.cart.add(CartLine('demo-bag', 'sand', 1));
      await mount(tester, const CheckoutPage(), scale: 1);
      final openVouchers = byId('checkout_list_vouchers_button');
      await reveal(tester, openVouchers);
      await tester.tap(openVouchers);
      await tester.pumpAndSettle();

      Finder card(String code) => byId('voucher_${code}_card');
      for (final code in ['DEMO20', 'VIPBOSS', 'LAMA']) {
        await reveal(tester, card(code));
        final ink = find.descendant(
          of: card(code),
          matching: find.byType(InkWell),
        );
        expect(tester.widget<InkWell>(ink).onTap, isNull);
      }
      await reveal(tester, card('VIPBOSS'), delta: -160);
      expect(find.text('Voucher ini khusus akun VIP.'), findsOneWidget);
      await tester.tap(card('VIPBOSS'));
      await tester.pumpAndSettle();
      expect(find.byType(VoucherPage), findsOneWidget);

      await reveal(tester, card('HEMAT10'), delta: -160);
      await tester.tap(card('HEMAT10'));
      await tester.pumpAndSettle();
      expect(find.byType(VoucherPage), findsNothing);
      final active = byId('checkout_active_voucher');
      final total = byId('checkout_final_total');
      await reveal(tester, active);
      expect(find.text('Kode aktif: HEMAT10'), findsOneWidget);
      await reveal(tester, total);
      expect(
        find.descendant(of: total, matching: find.text('Rp98.100')),
        findsOneWidget,
      );

      final input = byId('checkout_voucher_input');
      await reveal(tester, input, delta: -160);
      await tester.enterText(
        find.descendant(of: input, matching: find.byType(TextFormField)),
        'VIPBOSS',
      );
      final apply = byId('checkout_apply_voucher_button');
      await reveal(tester, apply);
      await tester.tap(apply);
      await tester.pumpAndSettle();
      await reveal(tester, byId('checkout_active_voucher'));
      expect(find.text('Kode aktif: HEMAT10'), findsOneWidget);
      await reveal(tester, total);
      expect(
        find.descendant(of: total, matching: find.text('Rp98.100')),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'voucher kedaluwarsa tampil di atas kolom dan pesanan tetap bisa dibuat',
    (tester) async {
      seed.cart.add(CartLine('demo-bag', 'sand', 1));
      await mount(tester, const CheckoutPage(), scale: 1);
      final container = ProviderScope.containerOf(
        tester.element(find.byType(CheckoutPage)),
      );
      final input = byId('checkout_voucher_input');
      await reveal(tester, input);
      await tester.enterText(
        find.descendant(of: input, matching: find.byType(TextFormField)),
        'LAMA',
      );
      final apply = byId('checkout_apply_voucher_button');
      await reveal(tester, apply);
      await tester.tap(apply);
      await tester.pumpAndSettle();

      final error = byId('checkout_voucher_error');
      await reveal(tester, error, delta: -160);
      expect(
        find.descendant(
          of: error,
          matching: find.text('Voucher sudah kedaluwarsa.'),
        ),
        findsOneWidget,
      );
      expect(
        tester.getBottomLeft(error).dy,
        lessThan(tester.getTopLeft(input).dy),
      );
      expect(byId('checkout_validation_error'), findsNothing);

      final total = byId('checkout_final_total');
      await reveal(tester, total);
      expect(
        find.descendant(of: total, matching: find.text('Rp107.000')),
        findsOneWidget,
      );
      final submit = byId('checkout_submit_button');
      await reveal(tester, submit);
      await tester.tap(submit);
      await tester.pumpAndSettle();
      expect(find.text('Detail pesanan'), findsOneWidget);
      final order = container.read(shopProvider).orders.single;
      expect(order.voucherCode, isEmpty);
      expect(order.total, 107000);
      expect(order.method, PaymentMethod.balance);
      expect(container.read(shopProvider).user!.balance, 9893000);
    },
  );

  testWidgets('akun VIP bisa menerapkan VIPBOSS dari daftar voucher', (
    tester,
  ) async {
    seed.sessionId = seed.users.singleWhere((u) => u.isVip).id;
    seed.cart.add(CartLine('demo-bag', 'sand', 2));
    await mount(tester, const CheckoutPage(), scale: 1);
    final openVouchers = byId('checkout_list_vouchers_button');
    await reveal(tester, openVouchers);
    await tester.tap(openVouchers);
    await tester.pumpAndSettle();
    final vipCard = byId('voucher_VIPBOSS_card');
    await reveal(tester, vipCard);
    await tester.tap(vipCard);
    await tester.pumpAndSettle();
    expect(find.byType(VoucherPage), findsNothing);
    await reveal(tester, byId('checkout_active_voucher'));
    expect(find.text('Kode aktif: VIPBOSS'), findsOneWidget);
  });

  testWidgets(
    'Test Lab menaruh Transisi pesanan di awal dan menyimpan isian saat bagian ditutup',
    (tester) async {
      await mount(tester, const TestLabPage());
      final orders = byId('lab_order_section');
      final summary = byId('lab_active_config_section');
      final mock = byId('lab_mock_section');
      final delay = byId('lab_delay_input');
      expect(
        tester.getTopLeft(orders).dy,
        lessThan(tester.getTopLeft(summary).dy),
      );
      expect(
        tester.getTopLeft(summary).dy,
        lessThan(tester.getTopLeft(mock).dy),
      );
      expect(byId('lab_active_config'), findsNothing);
      expect(delay, findsNothing);

      await tester.tap(orders);
      await tester.pumpAndSettle();
      expect(
        find.text('Masuk dan buat pesanan untuk menguji transisi.'),
        findsOneWidget,
      );
      await tester.tap(orders);
      await tester.pumpAndSettle();

      await tester.tap(mock);
      await tester.pumpAndSettle();
      final field = find.descendant(
        of: delay,
        matching: find.byType(TextFormField),
      );
      await tester.enterText(field, '150');
      await tester.tap(mock);
      await tester.pumpAndSettle();
      expect(delay, findsNothing);

      await tester.tap(mock);
      await tester.pumpAndSettle();
      expect(tester.widget<TextFormField>(field).controller!.text, '150');
      final saveDelay = byId('lab_delay_save_button');
      await reveal(tester, saveDelay);
      await tester.tap(saveDelay);
      await tester.pumpAndSettle();
      final container = ProviderScope.containerOf(
        tester.element(find.byType(TestLabPage)),
      );
      expect(container.read(shopProvider).lab.delayMs, 150);
    },
  );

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
    final bag = seed.product('demo-bag');
    final bagName = find.text(bag.name);
    await tester.scrollUntilVisible(
      bagName,
      160,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    expect(tester.widget<Text>(bagName).maxLines, 1);
    expect(tester.widget<Text>(bagName).overflow, TextOverflow.ellipsis);
    expect(
      find.byWidgetPredicate(
        (widget) => widget is ProductImage && widget.path == bag.images.first,
      ),
      findsOneWidget,
    );
    expect(find.text('Ongkir toko'), findsNothing);
    await tester.scrollUntilVisible(
      byId('checkout_submit_button'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(byId('checkout_submit_button'), findsOneWidget);
    expect(find.text('Ongkir (2 toko)'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
