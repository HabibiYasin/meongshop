import 'dart:convert';
import 'dart:io';

import 'package:meshop/data/local_repository.dart';
import 'package:meshop/data/seed_stores.dart';
import 'package:meshop/domain/models.dart';

/// Stable business-test data, independent of the editable application catalog.
Future<ShopState> loadDemoSeed() async {
  final data = Map<String, dynamic>.from(
    jsonDecode(await File('test/fixtures/demo_catalog.json').readAsString()),
  );
  data['users'] = seedDemoUsers();
  data['demoAddressesSeeded'] = true;
  return ShopState.fromJson(resolveSeedStores(data));
}
