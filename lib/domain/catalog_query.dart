import 'models.dart';

/// Price filters and ordering use the same starting price shown on each card.
class CatalogQuery {
  final String search, sort;
  final String? storeId, categoryId;
  final int? minimum, maximum;
  final bool inStock;
  const CatalogQuery({
    this.search = '',
    this.sort = 'name',
    this.storeId,
    this.categoryId,
    this.minimum,
    this.maximum,
    this.inStock = false,
  });
  static int startingPrice(Product p) => p.variants.isEmpty
      ? p.price
      : p.variants.map((v) => v.price).reduce((a, b) => a < b ? a : b);
  List<Product> apply(Iterable<Product> source) {
    final result = source
        .where(
          (p) =>
              (storeId == null || p.storeId == storeId) &&
              (categoryId == null || p.categoryId == categoryId) &&
              p.name.toLowerCase().contains(search.trim().toLowerCase()) &&
              (!inStock || p.stock > 0) &&
              (minimum == null || startingPrice(p) >= minimum!) &&
              (maximum == null || startingPrice(p) <= maximum!),
        )
        .toList();
    result.sort((a, b) {
      final result = switch (sort) {
        'low' => startingPrice(a).compareTo(startingPrice(b)),
        'high' => startingPrice(b).compareTo(startingPrice(a)),
        _ => a.name.compareTo(b.name),
      };
      return result == 0 ? a.id.compareTo(b.id) : result;
    });
    return result;
  }
}
