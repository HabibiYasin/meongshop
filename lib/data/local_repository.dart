import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as path;
import 'package:sqflite/sqflite.dart';

import '../domain/models.dart';
import 'seed_stores.dart';

String passwordDigest(String password, String salt) =>
    sha256.convert(utf8.encode('$salt:$password')).toString();

const demoAccountPassword = 'pass1234';
const demoAccounts = [
  (
    id: 'demo-user',
    email: 'normal@meshop.id',
    label: 'Normal',
    isBlocked: false,
    isVip: false,
    initialBalance: 10000000,
    defaultAddress: Address(
      id: 'demo-normal-address',
      recipient: 'Penerima Normal',
      phone: '081200000101',
      city: 'Jakarta',
      postalCode: '10110',
      detail: 'Jalan Contoh Normal No. 12',
    ),
  ),
  (
    id: 'demo-blocked',
    email: 'blocked@meshop.id',
    label: 'Blocked',
    isBlocked: true,
    isVip: false,
    initialBalance: 0,
    defaultAddress: null,
  ),
  (
    id: 'demo-vip',
    email: 'vipnormal@meshop.id',
    label: 'VIP',
    isBlocked: false,
    isVip: true,
    initialBalance: 100000000,
    defaultAddress: Address(
      id: 'demo-vip-address',
      recipient: 'Penerima VIP',
      phone: '081200000202',
      city: 'Bandung',
      postalCode: '40111',
      detail: 'Jalan Contoh VIP No. 25',
    ),
  ),
];

List<Json> seedDemoUsers() => demoAccounts.map((account) {
  final salt = 'meshop-${account.id}-v1';
  final address = account.defaultAddress;
  return <String, dynamic>{
    'id': account.id,
    'email': account.email,
    'name': 'Pengguna ${account.label}',
    'salt': salt,
    'passwordHash': passwordDigest(demoAccountPassword, salt),
    'isBlocked': account.isBlocked,
    'isVip': account.isVip,
    'balance': account.initialBalance,
    if (address != null) ...{
      'addresses': [address.toJson()],
      'primaryAddress': address.id,
    },
  };
}).toList();

Future<List<Json>> _loadVoucherSeed() async => objects(
  jsonDecode(await rootBundle.loadString('assets/seed/vouchers.json')),
);

Future<ShopState> loadSeed() async {
  final data = <String, dynamic>{};
  for (final name in ['stores', 'products', 'categories']) {
    data[name] = jsonDecode(
      await rootBundle.loadString('assets/seed/$name.json'),
    );
  }
  data['vouchers'] = await _loadVoucherSeed();
  data['users'] = seedDemoUsers();
  data['demoAddressesSeeded'] = true;
  return ShopState.fromJson(resolveSeedStores(data));
}

/// A versioned SQLite document committed atomically. No partial stock/order writes.
/// All mutations clone state and are serialized, including reset and mock settings.
class LocalRepository {
  final Database db;
  final Future<ShopState> Function() seed;
  late ShopState current;
  Future<void> _queue = Future.value();
  LocalRepository(this.db, {this.seed = loadSeed});
  static Future<LocalRepository> open() async {
    final db = await openDatabase(
      path.join(await getDatabasesPath(), 'meshop_v1.db'),
      version: 1,
      onCreate: (db, version) async {
        await db.execute(
          'CREATE TABLE app_state (id INTEGER PRIMARY KEY CHECK(id=1), payload TEXT NOT NULL)',
        );
      },
    );
    final repo = LocalRepository(db);
    await repo.initialize();
    return repo;
  }

  Future<void> initialize() async {
    final rows = await db.query('app_state', where: 'id = ?', whereArgs: [1]);
    if (rows.isEmpty) {
      current = await _newState();
      await _save(current);
    } else {
      final payload = jsonDecode(rows.single['payload'] as String) as Json;
      final saved = ShopState.fromJson(payload);
      final missingBalances = objects(payload['users'])
          .where((u) => u['balance'] == null)
          .map((u) => u['id'] as String)
          .toSet();
      final accountsChanged = _migrateDemoAccounts(saved, missingBalances);
      final vouchersChanged = await _migrateVipVoucher(saved);
      final stockChanged = await _migrateCatalogStock(saved);
      final logosChanged = await _migrateStoreLogos(saved);
      if (accountsChanged || vouchersChanged || stockChanged || logosChanged) {
        await _save(saved);
      }
      current = saved;
    }
  }

  Future<ShopState> _newState() async =>
      (await seed())..catalogStockUpdated = true;

  Future<bool> _migrateStoreLogos(ShopState state) async {
    const placeholder = 'assets/images/placeholder.png';
    if (!state.stores.any((store) => store.logo == placeholder)) return false;
    final bundledStores = objects(
      jsonDecode(await rootBundle.loadString('assets/seed/stores.json')),
    );
    final logos = {
      for (final store in bundledStores)
        store['id'] as String: store['logo'] as String,
    };
    var changed = false;
    for (var i = 0; i < state.stores.length; i++) {
      final store = state.stores[i];
      final logo = logos[store.id];
      if (store.logo != placeholder || logo == null || logo == placeholder) {
        continue;
      }
      state.stores[i] = Store.fromJson({...store.toJson(), 'logo': logo});
      changed = true;
    }
    return changed;
  }

  Future<bool> _migrateCatalogStock(ShopState state) async {
    if (state.catalogStockUpdated) return false;
    final catalog = await seed();
    final defaults = {
      for (final product in catalog.products) product.id: product,
    };
    for (final product in state.products) {
      final defaultProduct = defaults[product.id];
      if (defaultProduct == null) continue;

      if (product.variants.isEmpty && defaultProduct.variants.isEmpty) {
        product.baseStock = defaultProduct.baseStock;
      }
      for (final variant in product.variants) {
        final defaultVariant = defaultProduct.variant(variant.id);
        if (defaultVariant != null) variant.stock = defaultVariant.stock;
      }
    }
    state.catalogStockUpdated = true;
    return true;
  }

  Future<bool> _migrateVipVoucher(ShopState state) async {
    final index = state.vouchers.indexWhere((v) => v.code == 'VIPBOSS');
    if (index >= 0) {
      final existing = state.vouchers[index];
      if (existing.vipOnly) return false;
      state.vouchers[index] = Voucher.fromJson({
        ...existing.toJson(),
        'vipOnly': true,
      });
      return true;
    }

    final seedVouchers = await _loadVoucherSeed();
    final voucher = seedVouchers
        .where((v) => v['code'] == 'VIPBOSS')
        .firstOrNull;
    if (voucher == null) return false;
    state.vouchers.add(Voucher.fromJson(voucher));
    return true;
  }

  bool _migrateDemoAccounts(ShopState state, Set<String> missingBalances) {
    final seedAddresses = !state.demoAddressesSeeded;
    var changed = seedAddresses;
    for (final seedUser in seedDemoUsers().map(LocalUser.fromJson)) {
      var index = state.users.indexWhere((u) => u.email == seedUser.email);
      if (index == -1 && seedUser.id == 'demo-user') {
        index = state.users.indexWhere(
          (u) => u.id == seedUser.id && u.email == 'demo@meshop.test',
        );
      }
      if (index == -1) {
        state.users.add(seedUser);
        changed = true;
        continue;
      }
      final existing = state.users[index];
      if (existing.email != seedUser.email ||
          existing.salt != seedUser.salt ||
          existing.passwordHash != seedUser.passwordHash ||
          existing.isBlocked != seedUser.isBlocked ||
          existing.isVip != seedUser.isVip) {
        state.users[index] = LocalUser.fromJson({
          ...existing.toJson(),
          'email': seedUser.email,
          'salt': seedUser.salt,
          'passwordHash': seedUser.passwordHash,
          'isBlocked': seedUser.isBlocked,
          'isVip': seedUser.isVip,
        });
        changed = true;
      }
      if (seedUser.isBlocked && state.sessionId == existing.id) {
        state.sessionId = null;
        changed = true;
      }
      final user = state.users[index];
      if (missingBalances.contains(user.id)) {
        user.balance = seedUser.balance;
        changed = true;
      }
      if (seedAddresses &&
          user.addresses.isEmpty &&
          seedUser.addresses.isNotEmpty) {
        user.addresses.addAll(seedUser.addresses);
        user.primaryAddress = seedUser.primaryAddress;
      }
    }
    // An address intentionally deleted later should stay deleted on restart.
    state.demoAddressesSeeded = true;
    if (state.lab.errorOperation == 'register') {
      state.lab.errorOperation = null;
      changed = true;
    }
    return changed;
  }

  Future<void> _save(ShopState value) => db.transaction((txn) async {
    await txn.insert('app_state', {
      'id': 1,
      'payload': jsonEncode(value.toJson()),
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  });
  Future<T> transact<T>(T Function(ShopState state) action) {
    final result = Completer<T>();
    _queue = _queue.then((_) async {
      try {
        final next = current.clone();
        final value = action(next);
        await _save(next);
        current = next;
        result.complete(value);
      } catch (e, st) {
        result.completeError(e, st);
      }
    });
    return result.future;
  }

  Future<void> reset() {
    final result = Completer<void>();
    _queue = _queue.then((_) async {
      try {
        final next = await _newState();
        await _save(next);
        current = next;
        result.complete();
      } catch (e, st) {
        result.completeError(e, st);
      }
    });
    return result.future;
  }
}
