import '../domain/models.dart';

/// Optional inline store metadata overrides the matching stores.json entry.
/// A store shared by several products must declare consistent inline values.
Json resolveSeedStores(Json source) {
  final stores = <String, Json>{
    for (final store in objects(source['stores'])) store['id'] as String: store,
  };
  final inlineStores = <String, Json>{};
  for (final product in objects(source['products'])) {
    final inline = product['store'];
    if (inline == null) continue;
    if (inline is! Map) {
      throw FormatException(
        'store pada produk ${product['id']} harus objek JSON.',
      );
    }
    final metadata = Map<String, dynamic>.from(inline);
    final storeId = product['storeId'];
    if (metadata['id'] != null && metadata['id'] != storeId) {
      throw FormatException(
        'store.id harus sama dengan storeId pada produk ${product['id']}.',
      );
    }
    final previous = inlineStores.putIfAbsent(storeId as String, () => {});
    for (final field in ['name', 'description', 'logo', 'city']) {
      if (!metadata.containsKey(field)) continue;
      final value = metadata[field];
      if (value is! String || value.trim().isEmpty) {
        throw FormatException(
          'store.$field wajib berupa teks yang tidak kosong.',
        );
      }
      if (previous.containsKey(field) && previous[field] != value) {
        throw FormatException(
          'Data store $storeId berbeda antar produk pada field $field.',
        );
      }
      previous[field] = value;
    }
  }
  for (final entry in inlineStores.entries) {
    final merged = {...?stores[entry.key], 'id': entry.key, ...entry.value};
    for (final field in ['name', 'description', 'logo', 'city']) {
      if (merged[field] is! String ||
          (merged[field] as String).trim().isEmpty) {
        throw FormatException(
          'Toko ${entry.key} belum memiliki $field. Lengkapi store atau stores.json.',
        );
      }
    }
    stores[entry.key] = merged;
  }
  for (final product in objects(source['products'])) {
    if (!stores.containsKey(product['storeId'])) {
      throw FormatException(
        'Toko ${product['storeId']} pada produk ${product['id']} tidak ditemukan.',
      );
    }
  }
  return {...source, 'stores': stores.values.toList()};
}
