import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/models.dart';
import '../domain/catalog_query.dart';
import '../domain/rules.dart';
import '../state/shop_controller.dart';
import 'common.dart';
import 'account.dart';
import 'cart_checkout.dart';

const _productSortOptions = [
  DropdownMenuItem(
    value: 'name',
    child: Text('Nama A–Z', overflow: TextOverflow.ellipsis),
  ),
  DropdownMenuItem(
    value: 'low',
    child: Text('Harga terendah', overflow: TextOverflow.ellipsis),
  ),
  DropdownMenuItem(
    value: 'high',
    child: Text('Harga tertinggi', overflow: TextOverflow.ellipsis),
  ),
];

class CatalogPage extends ConsumerStatefulWidget {
  final bool home;
  final String? categoryId, storeId;
  const CatalogPage({
    super.key,
    this.home = false,
    this.categoryId,
    this.storeId,
  });
  @override
  ConsumerState<CatalogPage> createState() => _CatalogPageState();
}

class _CatalogPageState extends ConsumerState<CatalogPage> {
  final search = TextEditingController();
  String? category;
  String sort = 'name';
  int? minPrice, maxPrice;
  bool inStock = false, loading = true;
  String? error;
  @override
  void initState() {
    super.initState();
    category = widget.categoryId;
    Future.microtask(load);
  }

  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  Future<void> load() async {
    if (mounted) {
      setState(() {
        loading = true;
        error = null;
      });
    }
    try {
      await controller(ref).refresh();
    } catch (e) {
      error = e.toString();
    }
    if (mounted) setState(() => loading = false);
  }

  Future<void> filters() async {
    final minimum = TextEditingController(text: minPrice?.toString() ?? ''),
        maximum = TextEditingController(text: maxPrice?.toString() ?? '');
    var stock = inStock;
    var selected = category;
    String? validation;
    await showDialog<void>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, set) => AlertDialog(
          title: const Text('Filter pencarian'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                target(
                  'filter_category_input',
                  DropdownButtonFormField<String>(
                    initialValue: selected ?? 'all',
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Kategori'),
                    items: [
                      const DropdownMenuItem(
                        value: 'all',
                        child: Text('Semua kategori'),
                      ),
                      ...ref
                          .read(shopProvider)
                          .categories
                          .map(
                            (c) => DropdownMenuItem(
                              value: c.id,
                              child: Text(c.name),
                            ),
                          ),
                    ],
                    onChanged: (v) => selected = v == 'all' ? null : v,
                  ),
                ),
                const SizedBox(height: 16),
                Input(
                  id: 'filter_min_price_input',
                  label: 'Harga minimum (Rp)',
                  controller: minimum,
                  type: TextInputType.number,
                ),
                Input(
                  id: 'filter_max_price_input',
                  label: 'Harga maksimum (Rp)',
                  controller: maximum,
                  type: TextInputType.number,
                ),
                target(
                  'filter_stock_switch',
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Hanya stok tersedia'),
                    value: stock,
                    onChanged: (v) => set(() => stock = v),
                  ),
                ),
                if (validation != null)
                  Text(validation!, style: const TextStyle(color: Colors.red)),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Batal'),
            ),
            target(
              'filter_apply_button',
              FilledButton(
                onPressed: () {
                  final min = minimum.text.isEmpty
                          ? null
                          : int.tryParse(minimum.text),
                      max = maximum.text.isEmpty
                          ? null
                          : int.tryParse(maximum.text);
                  if ((minimum.text.isNotEmpty && min == null) ||
                      (maximum.text.isNotEmpty && max == null) ||
                      (min != null && min < 0) ||
                      (max != null && max < 0) ||
                      (min != null && max != null && min > max)) {
                    set(
                      () => validation = 'Masukkan rentang harga yang valid.',
                    );
                    return;
                  }
                  setState(() {
                    minPrice = min;
                    maxPrice = max;
                    inStock = stock;
                    category = selected;
                  });
                  Navigator.pop(context);
                },
                child: const Text('Terapkan'),
              ),
            ),
          ],
        ),
      ),
    );
    // Controllers outlive the dialog exit animation.
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(shopProvider);
    final products = CatalogQuery(
      search: search.text,
      sort: sort,
      storeId: widget.storeId,
      categoryId: category,
      minimum: minPrice,
      maximum: maxPrice,
      inStock: inStock,
    ).apply(s.products);
    final refreshButton = iconAction(
      'catalog_refresh_button',
      'Muat ulang katalog',
      Icons.refresh,
      load,
    );
    final searchField = target(
      'catalog_search_input',
      TextField(
        controller: search,
        onChanged: (_) => setState(() {}),
        decoration: InputDecoration(
          hintText: widget.home ? 'Cari produk' : 'Cari sesuatu yang kamu suka',
          prefixIcon: const Icon(Icons.search),
          suffixIcon: search.text.isEmpty
              ? null
              : iconAction(
                  'catalog_clear_search_button',
                  'Hapus pencarian',
                  Icons.close,
                  () {
                    search.clear();
                    setState(() {});
                  },
                ),
        ),
      ),
    );
    final cartCount = s.cart.fold(0, (count, line) => count + line.quantity);
    final homeHeader = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Image.asset(
          'assets/images/Logo Full.png',
          width: 156,
          height: 52,
          fit: BoxFit.contain,
          semanticLabel: appName,
          cacheWidth: 480,
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(child: searchField),
            const SizedBox(width: 8),
            target(
              'nav_cart',
              IconButton(
                tooltip: 'Buka keranjang ($cartCount barang)',
                onPressed: () {
                  FocusScope.of(context).unfocus();
                  open(context, const CartPage());
                },
                icon: Badge(
                  label: Text('$cartCount'),
                  child: const Icon(Icons.shopping_bag_outlined),
                ),
              ),
            ),
          ],
        ),
      ],
    );
    final body = loading
        ? const Center(child: CircularProgressIndicator())
        : error != null
        ? EmptyState(
            'Katalog belum termuat',
            error!,
            icon: Icons.cloud_off_outlined,
            action: ActionButton(
              id: 'catalog_retry_button',
              label: 'Coba lagi',
              action: load,
            ),
          )
        : RefreshIndicator(
            onRefresh: load,
            child: CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                  sliver: SliverList.list(
                    children: [
                      if (widget.home)
                        homeHeader
                      else ...[
                        Align(
                          alignment: Alignment.centerRight,
                          child: refreshButton,
                        ),
                        searchField,
                        const SizedBox(height: 16),
                      ],
                      if (widget.home) ...[
                        sectionTitle(context, 'Jelajahi kategori'),
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: s.categories
                                .map(
                                  (c) => Padding(
                                    padding: const EdgeInsets.only(right: 12),
                                    child: target(
                                      'category_${c.id}_button',
                                      InkWell(
                                        borderRadius: BorderRadius.circular(16),
                                        onTap: () => setState(
                                          () => category = category == c.id
                                              ? null
                                              : c.id,
                                        ),
                                        child: Container(
                                          width: 85,
                                          padding: const EdgeInsets.symmetric(
                                            vertical: 14,
                                          ),
                                          decoration: BoxDecoration(
                                            color: category == c.id
                                                ? const Color(0xFFD7ECE0)
                                                : Colors.white,
                                            borderRadius: BorderRadius.circular(
                                              16,
                                            ),
                                          ),
                                          child: Column(
                                            children: [
                                              Icon(
                                                categoryIcon(c.icon),
                                                color: accent,
                                              ),
                                              const SizedBox(height: 8),
                                              Text(
                                                c.name,
                                                style: const TextStyle(
                                                  fontSize: 11,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                )
                                .toList(),
                          ),
                        ),
                      ],
                      sectionTitle(
                        context,
                        widget.home ? 'Pilihan untuk harimu' : 'Produk',
                        trailing: target(
                          'catalog_result_count',
                          Text(
                            '${products.length} produk',
                            style: const TextStyle(fontSize: 12, color: muted),
                          ),
                        ),
                      ),
                      Row(
                        children: [
                          Expanded(
                            child: target(
                              'catalog_sort_input',
                              DropdownButtonFormField<String>(
                                isExpanded: true,
                                initialValue: sort,
                                decoration: const InputDecoration(
                                  isDense: true,
                                ),
                                items: _productSortOptions,
                                onChanged: (v) => setState(() => sort = v!),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          target(
                            'catalog_filter_button',
                            IconButton.filledTonal(
                              tooltip: 'Filter produk',
                              onPressed: filters,
                              icon: const Icon(Icons.tune),
                            ),
                          ),
                        ],
                      ),
                      if (category != null ||
                          minPrice != null ||
                          maxPrice != null ||
                          inStock)
                        Align(
                          alignment: Alignment.centerLeft,
                          child: target(
                            'catalog_reset_filter_button',
                            TextButton.icon(
                              onPressed: () => setState(() {
                                category = null;
                                minPrice = null;
                                maxPrice = null;
                                inStock = false;
                              }),
                              icon: const Icon(Icons.close, size: 16),
                              label: const Text('Reset filter'),
                            ),
                          ),
                        ),
                      const SizedBox(height: 16),
                    ],
                  ),
                ),
                if (products.isEmpty)
                  const SliverFillRemaining(
                    hasScrollBody: false,
                    child: EmptyState(
                      'Belum ada yang cocok',
                      'Coba kata kunci lain atau reset filter.',
                      icon: Icons.search_off,
                    ),
                  )
                else
                  _ProductGrid(products: products),
                const SliverPadding(
                  padding: EdgeInsets.fromLTRB(20, 0, 20, 16),
                  sliver: SliverToBoxAdapter(child: SessionNotice()),
                ),
              ],
            ),
          );
    return widget.home
        ? SafeArea(
            child: loading || error != null
                ? Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                        child: homeHeader,
                      ),
                      Expanded(child: body),
                    ],
                  )
                : body,
          )
        : PageFrame(
            title: widget.storeId == null
                ? 'Jelajahi produk'
                : s.store(widget.storeId!).name,
            child: body,
          );
  }
}

class _ProductGrid extends StatelessWidget {
  final List<Product> products;
  final bool storefront;
  const _ProductGrid({required this.products, this.storefront = false});

  @override
  Widget build(BuildContext context) => SliverPadding(
    padding: const EdgeInsets.symmetric(horizontal: 20),
    sliver: SliverLayoutBuilder(
      builder: (context, constraints) => SliverGrid.builder(
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: constraints.crossAxisExtent > 700
              ? 4
              : constraints.crossAxisExtent > 500
              ? 3
              : 2,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          mainAxisExtent: MediaQuery.textScalerOf(context).scale(295),
        ),
        itemCount: products.length,
        itemBuilder: (context, i) {
          final product = products[i];
          return ProductCard(
            product,
            targetId: storefront ? 'store_product_${product.id}_button' : null,
          );
        },
      ),
    ),
  );
}

class ProductCard extends StatelessWidget {
  final Product product;
  final String? targetId;
  const ProductCard(this.product, {super.key, this.targetId});
  @override
  Widget build(BuildContext context) {
    final p = product;
    final price = CatalogQuery.startingPrice(p);
    return target(
      targetId ?? 'product_${p.id}_card',
      Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () {
            FocusScope.of(context).unfocus();
            open(context, ProductPage(p.id));
          },
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    ProductImage(p.images.firstOrNull),
                    Positioned(
                      top: 9,
                      left: 9,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: .9),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: const Text(
                          'DEMO',
                          style: TextStyle(
                            fontSize: 9,
                            fontWeight: FontWeight.w700,
                            color: accent,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      p.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 7),
                    Text(
                      rupiah(price),
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: accent,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      p.stock == 0 ? 'Stok habis' : '${p.stock} tersedia',
                      style: TextStyle(
                        color: p.stock == 0 ? Colors.red : muted,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class StorePage extends ConsumerStatefulWidget {
  final String id;
  const StorePage(this.id, {super.key});

  @override
  ConsumerState<StorePage> createState() => _StorePageState();
}

class _StorePageState extends ConsumerState<StorePage> {
  final search = TextEditingController();
  String sort = 'name';

  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(shopProvider);
    final store = state.store(widget.id);
    final products = CatalogQuery(
      storeId: store.id,
      search: search.text,
      sort: sort,
    ).apply(state.products);
    return PageFrame(
      title: 'Toko',
      child: CustomScrollView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
            sliver: SliverList.list(
              children: [
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: ink,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(12),
                              child: SizedBox.square(
                                dimension: 64,
                                child: ColoredBox(
                                  color: Colors.white,
                                  child: ProductImage(
                                    store.logo,
                                    fit: BoxFit.contain,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    store.name,
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleLarge
                                        ?.copyWith(
                                          color: Colors.white,
                                          fontWeight: FontWeight.w700,
                                        ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    store.city,
                                    style: const TextStyle(
                                      color: Color(0xFFD7ECE0),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Text(
                          store.description,
                          style: const TextStyle(color: Color(0xFFD7ECE0)),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                target(
                  'store_search_input',
                  TextField(
                    controller: search,
                    textInputAction: TextInputAction.search,
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(
                      hintText: 'Cari di toko',
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: search.text.isEmpty
                          ? null
                          : iconAction(
                              'store_clear_search_button',
                              'Hapus pencarian toko',
                              Icons.close,
                              () {
                                search.clear();
                                setState(() {});
                              },
                            ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      flex: 2,
                      child: target(
                        'store_result_count',
                        Text(
                          '${products.length} produk',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 3,
                      child: target(
                        'store_sort_input',
                        DropdownButton<String>(
                          value: sort,
                          isExpanded: true,
                          underline: const SizedBox.shrink(),
                          items: _productSortOptions,
                          onChanged: (value) => setState(() => sort = value!),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (products.isEmpty)
            SliverFillRemaining(
              hasScrollBody: false,
              child: search.text.trim().isEmpty
                  ? const EmptyState(
                      'Toko ini belum punya produk',
                      'Produk toko akan muncul di sini.',
                    )
                  : const EmptyState(
                      'Produk tidak ditemukan',
                      'Coba kata kunci lain atau hapus pencarian.',
                      icon: Icons.search_off,
                    ),
            )
          else
            _ProductGrid(products: products, storefront: true),
          const SliverPadding(padding: EdgeInsets.only(bottom: 20)),
        ],
      ),
    );
  }
}

String _productPriceRange(Product product) {
  final lowest = CatalogQuery.startingPrice(product);
  if (product.variants.length < 2) return rupiah(lowest);

  final highest = product.variants
      .map((v) => v.price)
      .reduce((a, b) => a > b ? a : b);
  return lowest == highest
      ? rupiah(lowest)
      : '${rupiah(lowest)}-${rupiah(highest)}';
}

class ProductPage extends ConsumerStatefulWidget {
  final String id;
  const ProductPage(this.id, {super.key});
  @override
  ConsumerState<ProductPage> createState() => _ProductPageState();
}

class _ProductPageState extends ConsumerState<ProductPage> {
  bool updatingWishlist = false;
  int galleryIndex = 0;
  final gallery = PageController();
  @override
  void dispose() {
    gallery.dispose();
    super.dispose();
  }

  void showGalleryPage(int index) {
    if (gallery.hasClients) gallery.jumpToPage(index);
  }

  Future<void> toggleWishlist() async {
    setState(() => updatingWishlist = true);
    await perform(context, () async {
      if (await ensureLogin(context, ref)) {
        await controller(ref).wishlist(widget.id);
      }
    });
    if (mounted) setState(() => updatingWishlist = false);
  }

  Future<void> openPurchaseSheet({required bool buyNow}) async {
    if (ModalRoute.of(context)?.isCurrent != true) return;
    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      enableDrag: false,
      builder: (_) => _PurchaseSheet(productId: widget.id, buyNow: buyNow),
    );
    if (!mounted || confirmed != true) return;
    if (buyNow) {
      await open(context, const CheckoutPage());
    } else {
      toast(context, 'Ditambahkan ke keranjang.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(shopProvider), p = s.product(widget.id);
    final store = s.store(p.storeId);
    final stock = p.stock;
    final reviews = s.reviews.where((r) => r.productId == p.id).toList();
    final saved = s.user?.wishlist.contains(p.id) ?? false;
    const purchaseButtonStyle = ButtonStyle(
      padding: WidgetStatePropertyAll(
        EdgeInsets.symmetric(horizontal: 8, vertical: 12),
      ),
      minimumSize: WidgetStatePropertyAll(Size(0, 48)),
    );
    return PageFrame(
      title: 'Detail produk',
      actions: [
        iconAction(
          'product_cart_button',
          'Buka keranjang',
          Icons.shopping_bag_outlined,
          () => open(context, const CartPage()),
        ),
      ],
      bottomNavigationBar: Material(
        color: Theme.of(context).colorScheme.surface,
        elevation: 3,
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: target(
                      'product_${p.id}_add_cart_button',
                      FilledButton(
                        style: purchaseButtonStyle,
                        onPressed: stock == 0
                            ? null
                            : () => openPurchaseSheet(buyNow: false),
                        child: const Text(
                          'Tambah keranjang',
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: target(
                      'product_${p.id}_buy_now_button',
                      OutlinedButton(
                        style: purchaseButtonStyle,
                        onPressed: stock == 0
                            ? null
                            : () => openPurchaseSheet(buyNow: true),
                        child: const Text(
                          'Beli sekarang',
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Center(
                    child: target(
                      'product_${p.id}_wishlist_button',
                      IconButton.outlined(
                        tooltip: saved
                            ? 'Hapus dari wishlist'
                            : 'Simpan ke wishlist',
                        isSelected: saved,
                        icon: const Icon(Icons.favorite_border),
                        selectedIcon: const Icon(Icons.favorite),
                        onPressed: updatingWishlist ? null : toggleWishlist,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(22),
            child: SizedBox(
              height: 280,
              child: PageView(
                key: PageStorageKey('product_${p.id}_gallery'),
                controller: gallery,
                onPageChanged: (index) => setState(() => galleryIndex = index),
                children:
                    (p.images.isEmpty
                            ? ['assets/images/placeholder.png']
                            : p.images)
                        .map(
                          (image) => ProductImage(image, fit: BoxFit.contain),
                        )
                        .toList(),
              ),
            ),
          ),
          if (p.images.length > 1)
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                iconAction(
                  'product_gallery_previous',
                  'Gambar sebelumnya',
                  Icons.chevron_left,
                  galleryIndex == 0
                      ? null
                      : () => showGalleryPage(galleryIndex - 1),
                ),
                Flexible(
                  child: Text(
                    'Foto ${galleryIndex + 1} dari ${p.images.length}',
                    textAlign: TextAlign.center,
                  ),
                ),
                iconAction(
                  'product_gallery_next',
                  'Gambar berikutnya',
                  Icons.chevron_right,
                  galleryIndex >= p.images.length - 1
                      ? null
                      : () => showGalleryPage(galleryIndex + 1),
                ),
              ],
            ),
          const SizedBox(height: 20),
          const Text(
            'KOLEKSI DEMO',
            style: TextStyle(
              color: accent,
              letterSpacing: 2,
              fontSize: 10,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            p.name,
            style: Theme.of(context).textTheme.headlineSmall
                ?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 12),
          target(
            'product_${p.id}_price',
            Text(
              _productPriceRange(p),
              style: const TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.w800,
                color: accent,
              ),
            ),
          ),
          const SizedBox(height: 8),
          target(
            'product_${p.id}_stock',
            Text(
              'Stok tersedia: $stock',
              style: TextStyle(color: stock == 0 ? Colors.red : muted),
            ),
          ),
          sectionTitle(context, 'Cerita produknya'),
          Text(
            p.description,
            style: const TextStyle(height: 1.65, color: muted),
          ),
          const SizedBox(height: 22),
          target(
            'product_${p.id}_store_button',
            Surface(
              child: ListTile(
                contentPadding: EdgeInsets.zero,
                leading: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: SizedBox.square(
                    dimension: 44,
                    child: ProductImage(store.logo, fit: BoxFit.contain),
                  ),
                ),
                title: Text(store.name),
                subtitle: Text(store.city),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => open(context, StorePage(p.storeId)),
              ),
            ),
          ),
          sectionTitle(context, 'Ulasan (${reviews.length})'),
          if (reviews.isEmpty)
            const Text(
              'Belum ada ulasan. Selesaikan pesanan untuk berbagi pengalaman.',
              style: TextStyle(color: muted),
            ),
          ...reviews.map(
            (r) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Surface(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${r.rating}/5 ★',
                      style: const TextStyle(
                        color: accent,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(r.comment),
                  ],
                ),
              ),
            ),
          ),
          const SessionNotice(),
        ],
      ),
    );
  }
}

class _PurchaseSheet extends ConsumerStatefulWidget {
  final String productId;
  final bool buyNow;
  const _PurchaseSheet({required this.productId, required this.buyNow});

  @override
  ConsumerState<_PurchaseSheet> createState() => _PurchaseSheetState();
}

class _PurchaseSheetState extends ConsumerState<_PurchaseSheet> {
  String? variantId, error;
  int quantity = 1;
  bool submitting = false;

  Future<void> submit() async {
    if (submitting) return;
    setState(() {
      submitting = true;
      error = null;
    });
    try {
      final product = ref.read(shopProvider).product(widget.productId);
      Rules.line(product, variantId, quantity);
      if (widget.buyNow) {
        if (!await ensureLogin(context, ref)) return;
        await controller(ref).buyNow(product.id, variantId, quantity);
      } else {
        await controller(ref).addCart(product.id, variantId, quantity);
      }
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) setState(() => error = e.toString());
    } finally {
      if (mounted) setState(() => submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = ref.watch(shopProvider).product(widget.productId);
    final variant = p.variant(variantId);
    final stock = variant?.stock ?? p.stock;
    final hasVariants = p.variants.isNotEmpty;
    return PopScope(
      canPop: !submitting,
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 8, 0),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      widget.buyNow ? 'Beli sekarang' : 'Tambah keranjang',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                  iconAction(
                    'product_${p.id}_purchase_close_button',
                    'Tutup pilihan produk',
                    Icons.close,
                    submitting ? null : () => Navigator.pop(context),
                  ),
                ],
              ),
            ),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      variant == null
                          ? _productPriceRange(p)
                          : rupiah(variant.price),
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        color: accent,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      'Stok tersedia: $stock',
                      style: TextStyle(color: stock == 0 ? Colors.red : muted),
                    ),
                    if (hasVariants) ...[
                      sectionTitle(context, 'Pilih varian'),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final option in p.variants)
                            target(
                              'product_${p.id}_variant_${option.id}',
                              ChoiceChip(
                                label: Text(
                                  '${option.label} • ${rupiah(option.price)}${option.stock == 0 ? ' • habis' : ''}',
                                ),
                                selected: variantId == option.id,
                                onSelected: submitting || option.stock == 0
                                    ? null
                                    : (_) => setState(() {
                                        if (variantId != option.id) {
                                          quantity = 1;
                                        }
                                        variantId = option.id;
                                        error = null;
                                      }),
                              ),
                            ),
                        ],
                      ),
                    ],
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Jumlah',
                            style: TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ),
                        Quantity(
                          id: 'product_${p.id}_quantity',
                          value: quantity,
                          onChanged:
                              submitting || (hasVariants && variant == null)
                              ? null
                              : (n) => setState(() {
                                  if (n > stock) {
                                    error = 'Jumlah melebihi stok.';
                                  } else {
                                    quantity = n;
                                    error = null;
                                  }
                                }),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (error != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: target(
                        'product_${p.id}_purchase_error',
                        Text(
                          error!,
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.error,
                          ),
                        ),
                      ),
                    ),
                  target(
                    'product_${p.id}_purchase_confirm_button',
                    FilledButton(
                      onPressed: submitting ? null : submit,
                      child: Text(
                        submitting
                            ? 'Memproses…'
                            : widget.buyNow
                            ? 'Lanjut ke checkout'
                            : 'Tambah ke keranjang',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class WishlistPage extends ConsumerWidget {
  const WishlistPage({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final products = ref.watch(shopProvider).wishlistProducts.toList();
    return PageFrame(
      title: 'Wishlist',
      child: products.isEmpty
          ? const EmptyState(
              'Simpan yang kamu suka',
              'Tambahkan produk dari halaman detail.',
            )
          : ListView(
              padding: const EdgeInsets.all(20),
              children: [for (final product in products) WishlistItem(product)],
            ),
    );
  }
}

class WishlistItem extends ConsumerWidget {
  final Product product;
  const WishlistItem(this.product, {super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => target(
    'wishlist_${product.id}_item',
    ListTile(
      leading: SizedBox.square(
        dimension: 48,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: ProductImage(product.images.firstOrNull),
        ),
      ),
      title: Text(product.name, maxLines: 1, overflow: TextOverflow.ellipsis),
      onTap: () => open(context, ProductPage(product.id)),
      trailing: iconAction(
        'wishlist_${product.id}_remove_button',
        'Hapus dari wishlist',
        Icons.favorite,
        () => perform(context, () => controller(ref).wishlist(product.id)),
      ),
    ),
  );
}

class VoucherPage extends ConsumerWidget {
  final String? addressId, shipping;
  const VoucherPage({super.key}) : addressId = null, shipping = null;
  const VoucherPage.forCheckout({
    super.key,
    required this.addressId,
    required String this.shipping,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(shopProvider);
    final service = shipping;
    final choosing = service != null;
    int? subtotal;
    String? checkoutError;
    if (service != null) {
      final address = state.user?.addresses
          .where((a) => a.id == addressId)
          .firstOrNull;
      if (address == null) {
        checkoutError = 'Pilih alamat pengiriman di checkout.';
      } else {
        try {
          subtotal = Quote.calculate(state, address, service, '').subtotal;
        } on ShopException catch (e) {
          checkoutError = e.message;
        }
      }
    }

    return PageFrame(
      title: 'Voucher demo',
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            choosing
                ? 'Pilih satu voucher untuk diterapkan ke checkout.'
                : 'Masukkan kode atau pilih voucher saat checkout.',
          ),
          const SizedBox(height: 20),
          for (final voucher in state.vouchers)
            _VoucherCard(
              voucher: voucher,
              choosing: choosing,
              reason:
                  Rules.voucherUnavailableReason(
                    voucher,
                    now: state.lab.now,
                    isVip: state.user?.isVip ?? false,
                    subtotal: subtotal,
                  ) ??
                  checkoutError,
            ),
        ],
      ),
    );
  }
}

class _VoucherCard extends StatelessWidget {
  final Voucher voucher;
  final bool choosing;
  final String? reason;
  const _VoucherCard({
    required this.voucher,
    required this.choosing,
    this.reason,
  });

  @override
  Widget build(BuildContext context) {
    final unavailable = reason != null;
    final selectable = choosing && !unavailable;
    final discount = switch (voucher.type) {
      'percent' => 'Potongan ${voucher.value}%',
      'shipping' => 'Gratis ongkir',
      _ => rupiah(voucher.value),
    };
    final foreground = unavailable ? const Color(0xFF626262) : ink;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Semantics(
        identifier: 'voucher_${voucher.code}_card',
        button: choosing,
        enabled: choosing ? selectable : null,
        child: Material(
          color: unavailable ? const Color(0xFFEEEEEE) : Colors.white,
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: const BorderSide(color: Color(0xFFD9E3DD)),
          ),
          child: InkWell(
            onTap: selectable
                ? () => Navigator.pop(context, voucher.code)
                : null,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    voucher.code,
                    style: TextStyle(
                      color: unavailable ? foreground : accent,
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    '$discount • Min. ${rupiah(voucher.minimum)}',
                    style: TextStyle(color: foreground),
                  ),
                  Text(
                    'Maks. ${voucher.maximum == null ? 'tanpa batas' : rupiah(voucher.maximum!)}\n${stamp(voucher.starts)} – ${stamp(voucher.ends)}',
                    style: TextStyle(
                      color: unavailable ? foreground : muted,
                      fontSize: 12,
                    ),
                  ),
                  if (unavailable || voucher.vipOnly) ...[
                    const SizedBox(height: 6),
                    Text(
                      reason ?? 'Khusus akun VIP',
                      style: TextStyle(
                        color: foreground,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
