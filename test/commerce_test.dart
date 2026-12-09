import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:meshop/data/local_repository.dart';
import 'package:meshop/domain/models.dart';
import 'package:meshop/domain/rules.dart';
import 'package:meshop/domain/catalog_query.dart';

import 'support/demo_seed.dart';

import 'package:meshop/state/shop_controller.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  late LocalRepository repo;
  late ProviderContainer container;
  late ShopController app;
  Future<Database> database(String file) => databaseFactoryFfi.openDatabase(
    file,
    options: OpenDatabaseOptions(
      version: 1,
      onCreate: (db, _) => db.execute(
        'CREATE TABLE app_state (id INTEGER PRIMARY KEY CHECK(id=1), payload TEXT NOT NULL)',
      ),
    ),
  );
  setUp(() async {
    repo = LocalRepository(
      await database(inMemoryDatabasePath),
      seed: loadDemoSeed,
    );
    await repo.initialize();
    container = ProviderContainer(
      overrides: [repositoryProvider.overrideWithValue(repo)],
    );
    app = container.read(shopProvider.notifier);
  });
  tearDown(() async {
    container.dispose();
    await repo.db.close();
  });
  ShopState state() => container.read(shopProvider);
  Future<void> ready() async {
    await app.login('normal@meshop.id', 'pass1234');
    await app.saveAddress(
      Address(
        id: state().user!.primaryAddress!,
        recipient: 'Penerima Demo',
        phone: '081234567890',
        city: 'Jakarta',
        postalCode: '12345',
        detail: 'Jalan Pengujian 12',
      ),
    );
    await app.addCart('demo-bag', 'sand', 2);
  }

  Future<List<String>> checkout({
    String request = 'same-request',
    PaymentMethod method = PaymentMethod.bank,
    String voucher = '',
  }) => app.checkout(
    requestId: request,
    addressId: state().user!.primaryAddress!,
    shipping: 'regular',
    voucher: voucher,
    method: method,
    notes: {},
  );
  test('pencarian, kategori, rentang harga, stok dan urutan konsisten', () {
    final products = state().products;
    expect(
      const CatalogQuery(
        search: ' DEMO ',
        categoryId: 'daily',
        minimum: 80000,
        maximum: 90000,
        inStock: true,
        sort: 'high',
      ).apply(products).map((p) => p.id),
      ['demo-bag'],
    );
    expect(const CatalogQuery(search: 'tidak ada').apply(products), isEmpty);
    expect(
      const CatalogQuery(
        inStock: true,
        sort: 'low',
      ).apply(products).map((p) => p.id),
      ['demo-cup', 'demo-bag', 'demo-audio'],
    );
    expect(
      const CatalogQuery(sort: 'high').apply(products).first.id,
      'demo-audio',
    );
    expect(const CatalogQuery().apply(products).length, 4);
  });
  test('harga integer, ongkir per toko dan alokasi pembulatan', () {
    expect(Rules.shipping('Jakarta', 'Jakarta', 'regular'), 10000);
    expect(Rules.shipping('Bandung', 'Jakarta', 'express'), 30000);
    final split = Rules.allocate(20001, [89000, 249000]);
    expect(split.reduce((a, b) => a + b), 20001);
    expect(split.every((v) => v >= 0), true);
  });
  test('voucher minimum, waktu inklusif, plafon, total nonnegatif', () {
    final v = state().vouchers.firstWhere((v) => v.code == 'HEMAT10');
    expect(
      () => Rules.discount(v, 49999, 10000, v.starts),
      throwsA(isA<ShopException>()),
    );
    expect(Rules.discount(v, 50000, 10000, v.starts), 5000);
    expect(Rules.discount(v, 1000000, 10000, v.ends), 30000);
    expect(
      () => Rules.discount(
        v,
        50000,
        10000,
        v.ends.add(const Duration(microseconds: 1)),
      ),
      throwsA(isA<ShopException>()),
    );
    final huge = Voucher.fromJson({
      ...v.toJson(),
      'type': 'fixed',
      'value': 999999,
      'minimum': 0,
      'maximum': null,
    });
    expect(Rules.discount(huge, 1000, 0, v.starts), 1000);
    final free = state().vouchers.firstWhere((v) => v.code == 'ONGKIR');
    expect(Rules.discount(free, 100000, 40000, free.starts), 25000);
    expect(Rules.discount(free, 100000, 10000, free.starts), 10000);
  });
  test('varian wajib, stok varian dan batas kuantitas', () async {
    expect(state().product('demo-bag').stock, 17);
    await expectLater(
      app.addCart('demo-bag', null, 1),
      throwsA(isA<ShopException>()),
    );
    await expectLater(
      app.addCart('demo-bag', 'black', 1),
      throwsA(isA<ShopException>()),
    );
    await expectLater(
      app.addCart('demo-bag', 'sand', 13),
      throwsA(isA<ShopException>()),
    );
    await expectLater(
      app.addCart('demo-audio', null, 0),
      throwsA(isA<ShopException>()),
    );
  });
  test(
    'VIPBOSS dipulihkan untuk instalasi lama dan hanya berlaku untuk akun VIP',
    () async {
      await repo.transact(
        (s) => s.vouchers.removeWhere((v) => v.code == 'VIPBOSS'),
      );
      expect(repo.current.vouchers.any((v) => v.code == 'VIPBOSS'), isFalse);
      await repo.initialize();
      await repo.initialize();
      final vipVoucher = repo.current.vouchers.singleWhere(
        (v) => v.code == 'VIPBOSS',
      );
      expect(vipVoucher.vipOnly, isTrue);
      expect(
        repo.current.vouchers.where((v) => v.code == 'DEMO20').single.value,
        20000,
      );

      await ready();
      await expectLater(
        checkout(voucher: ' vipboss '),
        throwsA(
          isA<ShopException>().having(
            (e) => e.message,
            'pesan',
            'Voucher ini khusus akun VIP.',
          ),
        ),
      );
      expect(state().orders, isEmpty);
      expect(state().product('demo-bag').variant('sand')!.stock, 12);

      await app.logout();
      await app.login('vipnormal@meshop.id', 'pass1234');
      await app.addCart('demo-bag', 'sand', 2);
      await checkout(voucher: 'VIPBOSS');
      final order = state().orders.single;
      expect(order.voucherCode, 'VIPBOSS');
      expect(order.discount, 35600);
      expect(
        Rules.discount(
          vipVoucher,
          1000000,
          18000,
          state().lab.now,
          isVip: true,
        ),
        100000,
      );
    },
  );
  test('varian sama digabung; varian berbeda terpisah', () async {
    await app.addCart('demo-bag', 'sand', 1);
    await app.addCart('demo-bag', 'sand', 2);
    await app.addCart('demo-bag', 'olive', 1);
    expect(state().cart.length, 2);
    expect(state().cart.first.quantity, 3);
  });
  test('checkout perlu sesi, alamat dan pilihan', () async {
    await expectLater(
      app.checkout(
        requestId: 'a',
        addressId: 'none',
        shipping: 'regular',
        voucher: '',
        method: PaymentMethod.cod,
        notes: {},
      ),
      throwsA(isA<ShopException>()),
    );
    await app.login('normal@meshop.id', 'pass1234');
    await expectLater(
      app.checkout(
        requestId: 'b',
        addressId: 'none',
        shipping: 'regular',
        voucher: '',
        method: PaymentMethod.cod,
        notes: {},
      ),
      throwsA(isA<ShopException>()),
    );
    await ready();
    await app.cartSelectAll(false);
    await expectLater(checkout(), throwsA(isA<ShopException>()));
  });
  test(
    'checkout multi toko, ongkir dan diskon tepat; item tidak dipilih tetap',
    () async {
      await ready();
      await app.addCart('demo-audio', null, 1);
      await app.addCart('demo-bag', 'olive', 1);
      await app.cartSelect('demo-bag_olive', false);
      final ids = await checkout(voucher: 'DEMO20');
      final orders = state().orders;
      expect(ids.length, 2);
      expect(orders.map((o) => o.checkoutId).toSet().length, 1);
      expect(orders.fold(0, (n, o) => n + o.shippingCost), 28000);
      expect(orders.fold(0, (n, o) => n + o.discount), 20000);
      expect(orders.fold(0, (n, o) => n + o.total), 435000);
      expect(state().cart.single.id, 'demo-bag_olive');
      expect(state().product('demo-bag').variant('sand')!.stock, 10);
    },
  );
  test(
    'checkout simultan idempotent dan stok hanya berkurang sekali',
    () async {
      await ready();
      final results = await Future.wait([checkout(), checkout()]);
      expect(results[0], results[1]);
      expect(state().orders.length, 1);
      expect(state().product('demo-bag').variant('sand')!.stock, 10);
    },
  );
  test('validasi ulang stok dan harga sebelum commit; rollback utuh', () async {
    await ready();
    await app.lab((s) => s.product('demo-bag').variant('sand')!.stock = 1);
    await expectLater(checkout(), throwsA(isA<ShopException>()));
    expect(state().orders, isEmpty);
    expect(state().cart.single.quantity, 2);
    await app.lab((s) {
      s.product('demo-bag').variant('sand')!.stock = 12;
      s.product('demo-bag').variant('sand')!.price = 100000;
    });
    await expectLater(
      app.checkout(
        requestId: 'changed',
        addressId: state().user!.primaryAddress!,
        shipping: 'regular',
        voucher: '',
        method: PaymentMethod.bank,
        notes: {},
        expectedTotal: 196000,
      ),
      throwsA(isA<ShopException>()),
    );
    expect(state().orders, isEmpty);
  });
  test('Saldo didebit sekali untuk checkout banyak toko dan dikreditkan saat refund', () async {
    await ready();
    await app.addCart('demo-audio', null, 1);
    final results = await Future.wait([
      checkout(method: PaymentMethod.balance, voucher: 'DEMO20'),
      checkout(method: PaymentMethod.balance, voucher: 'DEMO20'),
    ]);
    expect(results[0], results[1]);
    final orders = state().orders;
    expect(orders.length, 2);
    expect(
      orders.every(
        (o) =>
            o.payment == PaymentState.paid &&
            o.status == Fulfillment.processing,
      ),
      isTrue,
    );
    expect(orders.fold(0, (total, o) => total + o.total), 435000);
    expect(state().user!.balance, 9565000);

    final returned = orders.firstWhere(
      (o) => o.lines.single.productId == 'demo-bag',
    );
    final cancelled = orders.firstWhere((o) => o.id != returned.id);
    await expectLater(
      app.requestReturn(returned.id, ReturnReason.damaged),
      throwsA(isA<ShopException>()),
    );
    await app.transition(returned.id, Fulfillment.shipped);
    await app.transition(returned.id, Fulfillment.delivered);
    await app.requestReturn(returned.id, ReturnReason.missing);
    expect(state().user!.balance, 9565000);
    expect(
      state().orders.firstWhere((o) => o.id == returned.id).returnReason,
      ReturnReason.missing,
    );
    await app.transition(returned.id, Fulfillment.returned);
    expect(state().user!.balance, 9565000 + returned.total);
    await expectLater(
      app.transition(returned.id, Fulfillment.returned),
      throwsA(isA<ShopException>()),
    );
    await app.transition(cancelled.id, Fulfillment.cancelled);
    expect(state().user!.balance, 10000000);
    expect(
      state().orders.every((o) => o.payment == PaymentState.refunded),
      isTrue,
    );
    expect(state().product('demo-bag').variant('sand')!.stock, 10);
    await app.logout();
    await app.login('vipnormal@meshop.id', 'pass1234');
    expect(state().user!.balance, 100000000);
  });

  test('saldo kurang mempertahankan keranjang dan nol tetap tersimpan saat dibuka ulang', () async {
    await ready();
    await app.lab((s) => s.user!.balance = 0);
    await expectLater(
      checkout(method: PaymentMethod.balance),
      throwsA(
        isA<ShopException>().having(
          (e) => e.message,
          'pesan',
          'Saldo tidak cukup.',
        ),
      ),
    );
    expect(state().orders, isEmpty);
    expect(state().checkoutRequests, isEmpty);
    expect(state().cart.single.quantity, 2);
    expect(state().product('demo-bag').variant('sand')!.stock, 12);
    await repo.initialize();
    expect(repo.current.user!.balance, 0);
  });

  test('gagal dan pending dapat retry tanpa pesanan baru', () async {
    await ready();
    final id = (await checkout()).single;
    await app.lab((s) => s.lab.nextPayment = PaymentResult.failed);
    await app.pay(id);
    expect(state().orders.single.payment, PaymentState.failed);
    expect(state().orders.single.group, OrderGroup.unpaid);
    await app.lab((s) => s.lab.nextPayment = PaymentResult.pending);
    await app.pay(id);
    expect(state().orders.single.payment, PaymentState.pending);
    await app.pay(id);
    expect(state().orders.single.payment, PaymentState.paid);
    expect(state().orders.single.status, Fulfillment.processing);
    expect(state().orders.single.group, OrderGroup.packing);
    expect(state().orders.length, 1);
    await expectLater(app.pay(id), throwsA(isA<ShopException>()));
    expect(state().product('demo-bag').variant('sand')!.stock, 10);
  });
  test('kedaluwarsa melepas reservasi tepat satu kali', () async {
    await ready();
    await checkout();
    await app.lab(
      (s) => s.lab.simulatedTime = s.lab.now.add(const Duration(minutes: 31)),
    );
    expect(state().orders.single.payment, PaymentState.expired);
    expect(state().orders.single.status, Fulfillment.cancelled);
    expect(state().product('demo-bag').variant('sand')!.stock, 12);
    await app.tick();
    await app.tick();
    expect(state().product('demo-bag').variant('sand')!.stock, 12);
    await expectLater(
      app.transition(state().orders.single.id, Fulfillment.cancelled),
      throwsA(isA<ShopException>()),
    );
  });
  test('hasil pembayaran expired membatalkan dan mengembalikan stok', () async {
    await ready();
    final id = (await checkout()).single;
    await app.lab((s) => s.lab.nextPayment = PaymentResult.expired);
    await app.pay(id);
    expect(state().orders.single.payment, PaymentState.expired);
    expect(state().product('demo-bag').variant('sand')!.stock, 12);
  });
  test('COD lunas saat selesai; transisi ilegal dan pembatalan setelah kirim ditolak', () async {
    await ready();
    final id = (await checkout(method: PaymentMethod.cod)).single;
    expect(state().orders.single.status, Fulfillment.processing);
    expect(state().orders.single.payment, PaymentState.unpaid);
    expect(state().orders.single.group, OrderGroup.shipping);
    expect(state().orders.single.statusLabel, 'Diproses');
    await expectLater(
      app.transition(id, Fulfillment.completed),
      throwsA(isA<ShopException>()),
    );
    await app.transition(id, Fulfillment.dispatching);
    expect(state().orders.single.statusLabel, 'Diproses');
    await app.transition(id, Fulfillment.shipped);
    expect(state().orders.single.group, OrderGroup.shipping);
    await expectLater(
      app.transition(id, Fulfillment.cancelled),
      throwsA(isA<ShopException>()),
    );
    await app.transition(id, Fulfillment.delivered);
    expect(state().orders.single.group, OrderGroup.shipping);
    expect(state().orders.single.statusLabel, 'Sampai');
    expect(state().orders.single.payment, PaymentState.unpaid);
    expect(state().orders.single.reserved, isTrue);
    await app.transition(id, Fulfillment.completed);
    expect(state().orders.single.group, OrderGroup.completed);
    expect(state().orders.single.reserved, isFalse);
    expect(state().orders.single.payment, PaymentState.paid);
    await expectLater(
      app.transition(id, Fulfillment.shipped),
      throwsA(isA<ShopException>()),
    );
    expect(state().product('demo-bag').variant('sand')!.stock, 10);
  });
  test('cancel sebelum kirim saja dan refund simulasi setelah lunas', () async {
    await ready();
    final id = (await checkout()).single;
    await app.pay(id);
    await app.transition(id, Fulfillment.cancelled);
    expect(state().orders.single.payment, PaymentState.refunded);
    expect(state().product('demo-bag').variant('sand')!.stock, 12);
    await expectLater(
      app.transition(id, Fulfillment.cancelled),
      throwsA(isA<ShopException>()),
    );
    expect(state().product('demo-bag').variant('sand')!.stock, 12);
  });
  test('snapshot tetap meskipun katalog, harga, alamat diedit', () async {
    await ready();
    await checkout();
    final old = state().orders.single.toJson();
    await app.lab((s) {
      s.product('demo-bag').variant('sand')!.price = 999;
      s.user!.addresses.clear();
      s.user!.primaryAddress = null;
    });
    expect(state().orders.single.toJson(), old);
  });
  test('akun lokal terisolasi: cart, alamat, wishlist, pesanan', () async {
    await ready();
    await app.wishlist('demo-bag');
    final id = (await checkout()).single;
    await app.addCart('demo-audio', null, 1);
    await app.logout();
    await app.login('vipnormal@meshop.id', 'pass1234');
    expect(state().user!.isVip, isTrue);
    final vipAddress = state().user!.addresses.single;
    expect(vipAddress.city, 'Bandung');
    expect(vipAddress.id, state().user!.primaryAddress);
    expect(state().user!.wishlist, isEmpty);
    expect(state().cart, isEmpty);
    expect(state().orders.where((o) => o.userId == state().user!.id), isEmpty);
    await expectLater(app.pay(id), throwsA(anything));
    await expectLater(
      app.transition(id, Fulfillment.cancelled),
      throwsA(anything),
    );
    await app.logout();
    await app.login('normal@meshop.id', 'pass1234');
    expect(state().user!.isVip, isFalse);
    expect(state().cart.single.productId, 'demo-audio');
    expect(state().user!.addresses.length, 1);
    expect(state().user!.addresses.single.id, isNot(vipAddress.id));
    expect(state().user!.wishlist, ['demo-bag']);
  });
  test(
    'login blocked menampilkan pesan khusus dan menjaga keranjang tamu',
    () async {
      await app.addCart('demo-audio', null, 1);
      await expectLater(
        app.login('blocked@meshop.id', 'wrong'),
        throwsA(
          isA<ShopException>().having(
            (e) => e.toString(),
            'pesan',
            'Email atau password salah.',
          ),
        ),
      );
      await expectLater(
        app.login(' BLOCKED@meshop.id ', 'pass1234', transferGuest: true),
        throwsA(
          isA<ShopException>().having(
            (e) => e.toString(),
            'pesan',
            'Akun ini diblokir.',
          ),
        ),
      );
      expect(state().sessionId, isNull);
      expect(state().guestCart.single.productId, 'demo-audio');
      expect(state().users.singleWhere((u) => u.isBlocked).cart, isEmpty);
    },
  );
  test('ulasan dibatasi pesanan selesai dan mencegah duplikat', () async {
    await ready();
    final id = (await checkout(method: PaymentMethod.cod)).single;
    final line = state().orders.single.lines.single.id;
    await expectLater(
      app.review(id, line, 5, 'Bagus'),
      throwsA(isA<ShopException>()),
    );
    await app.transition(id, Fulfillment.shipped);
    await app.transition(id, Fulfillment.completed);
    await expectLater(
      app.review(id, line, 6, 'Bagus'),
      throwsA(isA<ShopException>()),
    );
    await app.review(id, line, 5, 'Bagus untuk latihan');
    await expectLater(
      app.review(id, line, 4, 'Lagi'),
      throwsA(isA<ShopException>()),
    );
    expect(state().reviews.length, 1);
  });
  test(
    'beli lagi memakai stok dan harga terbaru, rollback bila satu item habis',
    () async {
      await ready();
      final id = (await checkout()).single;
      await app.lab(
        (s) => s.product('demo-bag').variant('sand')!.price = 50000,
      );
      await app.reorder(id);
      expect(
        state().product(state().cart.single.productId).priceFor('sand'),
        50000,
      );
      await app.lab((s) => s.product('demo-bag').variant('sand')!.stock = 0);
      await expectLater(app.reorder(id), throwsA(isA<ShopException>()));
      expect(state().cart.single.quantity, 2);
    },
  );
  test('error mock dikonsumsi sekali, retry berhasil; reset menghapus seluruh konfigurasi', () async {
    await ready();
    await app.lab((s) {
      s.lab.errorOperation = 'checkout';
      s.lab.delayMs = 1;
      s.lab.nextPayment = PaymentResult.failed;
      s.lab.simulatedTime = DateTime.utc(2030);
    });
    await expectLater(checkout(), throwsA(isA<ShopException>()));
    expect(state().lab.errorOperation, isNull);
    await checkout();
    expect(state().orders.length, 1);
    await app.reset();
    expect(state().sessionId, isNull);
    expect(state().orders, isEmpty);
    expect(state().lab.delayMs, 0);
    expect(state().lab.errorOperation, isNull);
    expect(state().lab.simulatedTime, isNull);
    expect(state().lab.nextPayment, PaymentResult.success);
    expect(state().product('demo-bag').variant('sand')!.stock, 12);
  });
  test(
    'database di disk bertahan setelah close/reopen; seed tidak menimpa',
    () async {
      await ready();
      final orderId = (await checkout()).single;
      final dir = await Directory.systemTemp.createTemp('meshop-test-');
      final file = '${dir.path}/persist.db';
      var seedLoads = 0;
      Future<ShopState> seed() async {
        seedLoads++;
        return state().clone();
      }

      final disk = LocalRepository(await database(file), seed: seed);
      await disk.initialize();
      await disk.transact((s) {
        s.sessionId = 'demo-user';
        s.user!.wishlist.add('demo-bag');
        s.user!.cart.add(CartLine('demo-audio', null, 2));
        s.product('demo-audio').baseStock = 3;
      });
      await disk.db.close();
      final reopened = LocalRepository(await database(file), seed: seed);
      await reopened.initialize();
      expect(seedLoads, 1);
      expect(reopened.current.user!.email, 'normal@meshop.id');
      expect(reopened.current.cart.single.quantity, 2);
      expect(reopened.current.user!.wishlist, ['demo-bag']);
      expect(reopened.current.product('demo-audio').stock, 3);
      expect(
        reopened.current.user!.addresses.single.detail,
        'Jalan Pengujian 12',
      );
      expect(reopened.current.orders.single.id, orderId);
      expect(reopened.current.orders.single.reserved, true);
      expect(reopened.current.checkoutRequests, isNotEmpty);
      await reopened.db.close();
      await dir.delete(recursive: true);
    },
  );
  test(
    'migrasi akun menambahkan skenario login tanpa mereset data lama',
    () async {
      await ready();
      final orderId = (await checkout()).single;
      final legacy = {
        ...state().toJson(),
        'demoAddressesSeeded': false,
        'users': [
          {
            ...state().user!.toJson(),
            'balance': null,
            'email': 'demo@meshop.test',
            'name': 'Nama lama',
            'salt': 'meshop-demo-v1',
            'passwordHash': passwordDigest('Demo123!', 'meshop-demo-v1'),
          },
          {
            'id': 'user-legacy',
            'email': 'blocked@meshop.id',
            'name': 'Akun lama',
            'salt': 'salt-lama',
            'passwordHash': passwordDigest('Password2', 'salt-lama'),
          },
        ],
        'sessionId': 'user-legacy',
        'lab': {...state().lab.toJson(), 'errorOperation': 'register'},
      };
      await repo.db.update('app_state', {'payload': jsonEncode(legacy)});

      final upgraded = LocalRepository(
        repo.db,
        seed: () => throw StateError('Reseed'),
      );
      await upgraded.initialize();
      final migrated = upgraded.current;
      expect(migrated.sessionId, isNull);
      expect(migrated.lab.errorOperation, isNull);
      expect(migrated.users.singleWhere((u) => u.isBlocked).id, 'user-legacy');
      final vip = migrated.users.singleWhere((u) => u.isVip);
      expect(vip.email, 'vipnormal@meshop.id');
      expect(vip.balance, 100000000);
      expect(vip.addresses.single.id, vip.primaryAddress);
      final normal = migrated.users.singleWhere(
        (u) => u.email == 'normal@meshop.id',
      );
      expect(normal.id, 'demo-user');
      expect(normal.name, 'Nama lama');
      expect(normal.balance, 10000000);
      expect(normal.addresses.single.detail, 'Jalan Pengujian 12');
      expect(normal.passwordHash, passwordDigest('pass1234', normal.salt));
      expect(migrated.orders.single.id, orderId);
      expect(migrated.orders.single.userId, normal.id);

      await upgraded.initialize();
      expect(upgraded.current.toJson(), migrated.toJson());
    },
  );
  test(
    'alamat default migrasi sekali untuk akun lama yang belum punya alamat',
    () async {
      final legacy = state().clone()..demoAddressesSeeded = false;
      for (final user in legacy.users) {
        user.addresses.clear();
        user.primaryAddress = null;
      }
      await repo.db.update('app_state', {
        'payload': jsonEncode(legacy.toJson()),
      });
      await repo.initialize();

      final normal = repo.current.users.singleWhere(
        (u) => u.email == 'normal@meshop.id',
      );
      final vip = repo.current.users.singleWhere((u) => u.isVip);
      expect(normal.primaryAddress, normal.addresses.single.id);
      expect(vip.primaryAddress, vip.addresses.single.id);
      expect(
        repo.current.users.singleWhere((u) => u.isBlocked).addresses,
        isEmpty,
      );

      await app.login('normal@meshop.id', 'pass1234');
      await app.deleteAddress(normal.primaryAddress!);
      await repo.initialize();
      expect(repo.current.user!.addresses, isEmpty);
      expect(repo.current.user!.primaryAddress, isNull);
      expect(
        repo.current.users.singleWhere((u) => u.isVip).addresses.single.id,
        vip.primaryAddress,
      );
    },
  );
}
