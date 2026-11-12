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
Future<ShopState> loadSeed() async {
  final data = <String, dynamic>{};
  for (final name in ['stores', 'products', 'categories', 'vouchers']) {
    data[name] = jsonDecode(
      await rootBundle.loadString('assets/seed/$name.json'),
    );
  }
  data['users'] = [
    {
      'id': 'demo-user',
      'email': 'demo@meshop.test',
      'name': 'Pengguna Demo',
      'salt': 'meshop-demo-v1',
      'passwordHash': passwordDigest('Demo123!', 'meshop-demo-v1'),
    },
  ];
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
      current = await seed();
      await _save(current);
    } else {
      current = ShopState.fromJson(
        jsonDecode(rows.single['payload'] as String),
      );
    }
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
        final next = await seed();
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
