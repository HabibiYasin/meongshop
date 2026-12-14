import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:meshop/data/local_repository.dart';
import 'package:meshop/domain/models.dart';
import 'package:meshop/domain/rules.dart';
import 'package:meshop/state/shop_controller.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  test('akun Normal dan VIP punya alamat utama yang berbeda', () async {
    final state = await loadSeed();
    final normal = state.users.singleWhere(
      (u) => u.email == 'normal@meshop.id',
    );
    final vip = state.users.singleWhere(
      (u) => u.email == 'vipnormal@meshop.id',
    );
    final normalAddress = normal.addresses.single;
    final vipAddress = vip.addresses.single;
    expect(normal.primaryAddress, normalAddress.id);
    expect(vip.primaryAddress, vipAddress.id);
    expect(normalAddress.city, 'Jakarta');
    expect(vipAddress.city, 'Bandung');
    expect(normalAddress.phone, isNot(vipAddress.phone));
    expect(normalAddress.detail, isNot(vipAddress.detail));
    expect(() => Rules.address(normalAddress), returnsNormally);
    expect(() => Rules.address(vipAddress), returnsNormally);
  });
  test(
    'katalog aplikasi: ID, relasi toko/kategori, harga dan stok valid',
    () async {
      final state = await loadSeed();
      expect(state.products, isNotEmpty);
      expect(state.stores.map((s) => s.id).toSet().length, state.stores.length);
      expect(
        state.products.map((p) => p.id).toSet().length,
        state.products.length,
      );
      int expectedStock(int price) => switch (price) {
        >= 5000000 => 1,
        >= 1000000 => 3,
        _ => 5,
      };
      for (final p in state.products) {
        expect(state.stores.any((s) => s.id == p.storeId), isTrue);
        expect(state.categories.any((c) => c.id == p.categoryId), isTrue);
        expect(p.name.trim(), isNotEmpty);
        expect(p.description.trim(), isNotEmpty);
        expect(p.price, greaterThanOrEqualTo(0));
        expect(p.variants.map((v) => v.id).toSet().length, p.variants.length);
        for (final v in p.variants) {
          expect(v.attributes, isNotEmpty);
          expect(v.price, greaterThanOrEqualTo(0));
          expect(v.stock, expectedStock(v.price), reason: v.id);
        }
        if (p.variants.isEmpty) {
          expect(p.stock, expectedStock(p.price), reason: p.id);
        } else {
          expect(p.stock, p.variants.fold(0, (total, v) => total + v.stock));
        }
      }
    },
  );
  test(
    'foto dan logo katalog tersedia dalam asset bundle dengan nama persis',
    () async {
      final state = await loadSeed();
      expect(state.store('7k').logo, 'assets/images/store-7kilo.png');
      expect(state.store('esd').logo, 'assets/images/store-eatsand.png');
      expect(state.store('spz').logo, 'assets/images/store-spizartel.png');
      final files = {
        'assets/images/placeholder.png',
        ...state.stores.map((s) => s.logo),
        ...state.products.expand((p) => p.images),
      };
      final actualNames = Directory('assets/images')
          .listSync()
          .map((f) => f.path.replaceAll('\\', '/'))
          .toSet();
      for (final path in files) {
        expect(actualNames, contains(path));
        expect((await rootBundle.load(path)).lengthInBytes, greaterThan(0));
      }
    },
  );
  test(
    'produk katalog pengguna dapat checkout lintas toko dan menyelesaikan COD',
    () async {
      final db = await databaseFactoryFfi.openDatabase(
        inMemoryDatabasePath,
        options: OpenDatabaseOptions(
          version: 1,
          onCreate: (db, _) => db.execute(
            'CREATE TABLE app_state (id INTEGER PRIMARY KEY CHECK(id=1), payload TEXT NOT NULL)',
          ),
        ),
      );
      final repo = LocalRepository(db);
      await repo.initialize();
      final container = ProviderContainer(
        overrides: [repositoryProvider.overrideWithValue(repo)],
      );
      addTearDown(() async {
        container.dispose();
        await db.close();
      });
      final app = container.read(shopProvider.notifier);
      await app.login('normal@meshop.id', 'pass1234');
      final expectedStocks = <String, int>{};
      for (final store in repo.current.stores) {
        final product = repo.current.products
            .where((p) => p.storeId == store.id && p.stock > 0)
            .firstOrNull;
        if (product == null) continue;
        final variant = product.variants.where((v) => v.stock > 0).firstOrNull;
        expectedStocks[product.id] = product.stock;
        await app.addCart(product.id, variant?.id, 1);
      }
      expect(expectedStocks, isNotEmpty);
      final ids = await app.checkout(
        requestId: 'actual-catalog-checkout',
        addressId: repo.current.user!.primaryAddress!,
        shipping: 'regular',
        voucher: '',
        method: PaymentMethod.cod,
        notes: {},
      );
      expect(ids.length, expectedStocks.length);
      expect(repo.current.orders.map((o) => o.checkoutId).toSet().length, 1);
      for (final id in ids) {
        final order = repo.current.orders.firstWhere((o) => o.id == id);
        expect(order.storeName, repo.current.store(order.storeId).name);
        expect(order.total, greaterThanOrEqualTo(0));
        final line = order.lines.single;
        expect(
          repo.current.product(line.productId).stock,
          expectedStocks[line.productId]! - 1,
        );
        await app.transition(id, Fulfillment.shipped);
        await app.transition(id, Fulfillment.completed);
        expect(
          repo.current.orders.firstWhere((o) => o.id == id).payment,
          PaymentState.paid,
        );
      }

      final legacy = repo.current.toJson()..remove('catalogStockUpdated');
      await db.update('app_state', {'payload': jsonEncode(legacy)});
      await repo.initialize();
      expect(repo.current.catalogStockUpdated, isTrue);
      expect(repo.current.user!.email, 'normal@meshop.id');
      expect(repo.current.toJson()['orders'], legacy['orders']);
      for (final entry in expectedStocks.entries) {
        expect(repo.current.product(entry.key).stock, entry.value);
      }

      // Later stock changes should survive opening the same database again.
      final line = repo.current.orders.first.lines.single;
      await repo.transact((state) {
        state.product(line.productId).changeStock(line.variantId, -1);
      });
      await repo.initialize();
      expect(
        repo.current.product(line.productId).stock,
        expectedStocks[line.productId]! - 1,
      );

      final savedWithOldLogo = repo.current.toJson();
      final stores = objects(savedWithOldLogo['stores']);
      stores.firstWhere((s) => s['id'] == 'spz')['logo'] =
          'assets/images/placeholder.png';
      stores.firstWhere((s) => s['id'] == '7k')['logo'] =
          'assets/images/custom-logo.png';
      savedWithOldLogo['stores'] = stores;
      await db.update('app_state', {'payload': jsonEncode(savedWithOldLogo)});
      await repo.initialize();
      expect(
        repo.current.store('spz').logo,
        'assets/images/store-spizartel.png',
      );
      expect(repo.current.store('7k').logo, 'assets/images/custom-logo.png');
      expect(repo.current.toJson()['orders'], savedWithOldLogo['orders']);
      final persisted =
          (await db.query('app_state')).single['payload'] as String;
      expect(persisted, contains('assets/images/store-spizartel.png'));
    },
  );
}
