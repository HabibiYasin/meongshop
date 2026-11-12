import 'package:flutter_test/flutter_test.dart';
import 'package:meshop/data/seed_stores.dart';
import 'package:meshop/domain/models.dart';

void main() {
  final store = {
    'id': 'store-a',
    'name': 'Toko Demo',
    'description': 'Deskripsi demo',
    'logo': 'assets/images/placeholder.png',
    'city': 'Bandung',
  };
  test(
    'store inline memperbarui toko yang dibaca aplikasi dan mempertahankan ID',
    () {
      final data = resolveSeedStores({
        'stores': [store],
        'products': [
          {
            'id': 'p1',
            'storeId': 'store-a',
            'store': {'id': 'store-a', 'name': 'Nama Baru'},
          },
        ],
      });
      expect(Store.fromJson(objects(data['stores']).single).name, 'Nama Baru');
      expect(objects(data['stores']).single['city'], 'Bandung');
    },
  );
  test('produk lama tanpa store inline tetap didukung; toko baru bisa didefinisikan inline', () {
    final data = resolveSeedStores({
      'stores': [store],
      'products': [
        {'id': 'p1', 'storeId': 'store-a'},
        {
          'id': 'p2',
          'storeId': 'store-b',
          'store': {...store, 'id': 'store-b'},
        },
      ],
    });
    expect(objects(data['stores']).map((s) => s['id']), ['store-a', 'store-b']);
  });
  test(
    'ID tidak cocok, metadata bertentangan, dan toko tidak lengkap ditolak',
    () {
      for (final products in [
        [
          {
            'id': 'p1',
            'storeId': 'store-a',
            'store': {'id': 'wrong'},
          },
        ],
        [
          {
            'id': 'p1',
            'storeId': 'store-a',
            'store': {'name': 'Satu'},
          },
          {
            'id': 'p2',
            'storeId': 'store-a',
            'store': {'name': 'Dua'},
          },
        ],
        [
          {
            'id': 'p1',
            'storeId': 'new',
            'store': {'name': 'Belum Lengkap'},
          },
        ],
        [
          {'id': 'p1', 'storeId': 'missing'},
        ],
      ]) {
        expect(
          () => resolveSeedStores({
            'stores': [store],
            'products': products,
          }),
          throwsFormatException,
        );
      }
    },
  );
}
