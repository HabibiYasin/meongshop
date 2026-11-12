import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/models.dart';
import '../domain/catalog_query.dart';
import '../state/shop_controller.dart';
import 'common.dart';
import 'account.dart';
import 'cart_checkout.dart';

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
                      if (widget.home) ...[
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(9),
                              decoration: BoxDecoration(
                                color: accent,
                                borderRadius: BorderRadius.circular(13),
                              ),
                              child: const Icon(
                                Icons.shopping_bag_rounded,
                                color: Colors.white,
                                size: 24,
                              ),
                            ),
                            const SizedBox(width: 10),
                            const Expanded(
                              child: Align(
                                alignment: Alignment.centerLeft,
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(
                                    'meshop',
                                    style: TextStyle(
                                      fontSize: 28,
                                      fontWeight: FontWeight.w900,
                                      letterSpacing: -1,
                                      color: ink,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFE2ECE5),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: const Text(
                                'SANDBOX',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                  color: accent,
                                  letterSpacing: 1,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 22),
                        const Text(
                          'Temukan hal kecil,\nuntuk hari yang lebih baik.',
                          style: TextStyle(
                            fontSize: 27,
                            fontWeight: FontWeight.w800,
                            height: 1.2,
                            color: ink,
                          ),
                        ),
                        const SizedBox(height: 20),
                      ],
                      Align(
                        alignment: Alignment.centerRight,
                        child: iconAction(
                          'catalog_refresh_button',
                          'Muat ulang katalog',
                          Icons.refresh,
                          load,
                        ),
                      ),
                      target(
                        'catalog_search_input',
                        TextField(
                          controller: search,
                          onChanged: (_) => setState(() {}),
                          decoration: InputDecoration(
                            hintText: 'Cari sesuatu yang kamu suka',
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
                      ),
                      const SizedBox(height: 16),
                      if (widget.home) ...[
                        Container(
                          padding: const EdgeInsets.all(22),
                          decoration: BoxDecoration(
                            color: ink,
                            borderRadius: BorderRadius.circular(22),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'RUANG MENCOBA, BEBAS EKSPLORASI',
                                style: TextStyle(
                                  color: Color(0xFFA6D5BC),
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 1.5,
                                ),
                              ),
                              const SizedBox(height: 12),
                              const Text(
                                'Belanja pertama,\ncerita baru.',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 27,
                                  fontWeight: FontWeight.w700,
                                  height: 1.15,
                                ),
                              ),
                              const SizedBox(height: 10),
                              const Text(
                                'Coba voucher HEMAT10 • Diskon 10%\nMin. Rp50.000, maks. Rp30.000',
                                style: TextStyle(
                                  color: Color(0xFFD7E7DD),
                                  height: 1.5,
                                ),
                              ),
                              const SizedBox(height: 10),
                              target(
                                'banner_vouchers_button',
                                TextButton(
                                  onPressed: () =>
                                      open(context, const VoucherPage()),
                                  style: TextButton.styleFrom(
                                    foregroundColor: Colors.white,
                                    padding: EdgeInsets.zero,
                                  ),
                                  child: const Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Flexible(child: Text('Jelajahi voucher')),
                                      SizedBox(width: 8),
                                      Icon(Icons.arrow_forward, size: 17),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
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
                                items: const [
                                  DropdownMenuItem(
                                    value: 'name',
                                    child: Text('Nama A–Z'),
                                  ),
                                  DropdownMenuItem(
                                    value: 'low',
                                    child: Text('Harga terendah'),
                                  ),
                                  DropdownMenuItem(
                                    value: 'high',
                                    child: Text('Harga tertinggi'),
                                  ),
                                ],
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
                  SliverPadding(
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
                          mainAxisExtent: MediaQuery.textScalerOf(context)
                              .scale(295),
                        ),
                        itemCount: products.length,
                        itemBuilder: (context, i) => ProductCard(products[i]),
                      ),
                    ),
                  ),
                const SliverPadding(
                  padding: EdgeInsets.fromLTRB(20, 0, 20, 16),
                  sliver: SliverToBoxAdapter(child: SessionNotice()),
                ),
              ],
            ),
          );
    return widget.home
        ? SafeArea(child: body)
        : PageFrame(
            title: widget.storeId == null
                ? 'Jelajahi produk'
                : s.store(widget.storeId!).name,
            child: body,
          );
  }
}

class ProductCard extends StatelessWidget {
  final Product product;
  const ProductCard(this.product, {super.key});
  @override
  Widget build(BuildContext context) {
    final p = product;
    final price = CatalogQuery.startingPrice(p);
    return target(
      'product_${p.id}_card',
      Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => open(context, ProductPage(p.id)),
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

class CategoryPage extends ConsumerWidget {
  const CategoryPage({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) => PageFrame(
    title: 'Temukan kategorimu',
    child: ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const Text(
          'Barang kecil untuk kebutuhan sehari-hari.',
          style: TextStyle(color: muted),
        ),
        const SizedBox(height: 20),
        ...ref
            .watch(shopProvider)
            .categories
            .map(
              (c) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: target(
                  'category_${c.id}_card',
                  Surface(
                    child: ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: CircleAvatar(
                        backgroundColor: const Color(0xFFE1EEE7),
                        child: Icon(categoryIcon(c.icon), color: accent),
                      ),
                      title: Text(c.name),
                      trailing: const Icon(Icons.arrow_forward),
                      onTap: () => open(context, CatalogPage(categoryId: c.id)),
                    ),
                  ),
                ),
              ),
            ),
      ],
    ),
  );
}

class StorePage extends ConsumerWidget {
  final String id;
  const StorePage(this.id, {super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(shopProvider), store = s.store(id);
    return PageFrame(
      title: 'Tentang toko',
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Surface(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: SizedBox(
                    width: 70,
                    height: 70,
                    child: ProductImage(store.logo),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  store.name,
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                Text(store.city, style: const TextStyle(color: muted)),
                const SizedBox(height: 12),
                Text(store.description),
                const SessionNotice(),
              ],
            ),
          ),
          const SizedBox(height: 16),
          ActionButton(
            id: 'store_${id}_products_button',
            label: 'Lihat semua produk toko',
            action: () async {
              await open(context, CatalogPage(storeId: id));
            },
          ),
          ...s.products
              .where((p) => p.storeId == id)
              .map(
                (p) => Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: target(
                    'store_product_${p.id}_button',
                    ListTile(
                      title: Text(p.name),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => open(context, ProductPage(p.id)),
                    ),
                  ),
                ),
              ),
        ],
      ),
    );
  }
}

class ProductPage extends ConsumerStatefulWidget {
  final String id;
  const ProductPage(this.id, {super.key});
  @override
  ConsumerState<ProductPage> createState() => _ProductPageState();
}

class _ProductPageState extends ConsumerState<ProductPage> {
  String? variant;
  int quantity = 1;
  final gallery = PageController();
  @override
  void dispose() {
    gallery.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(shopProvider),
        p = s.product(widget.id),
        v = p.variant(variant);
    final price = v?.price ?? p.price, stock = v?.stock ?? p.stock;
    final reviews = s.reviews.where((r) => r.productId == p.id).toList();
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
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(22),
            child: SizedBox(
              height: 280,
              child: PageView(
                controller: gallery,
                children:
                    (p.images.isEmpty
                            ? ['assets/images/placeholder.png']
                            : p.images)
                        .map((image) => ProductImage(image))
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
                  () => gallery.previousPage(
                    duration: Duration.zero,
                    curve: Curves.linear,
                  ),
                ),
                Flexible(
                  child: Text(
                    '${p.images.length} foto lokal',
                    textAlign: TextAlign.center,
                  ),
                ),
                iconAction(
                  'product_gallery_next',
                  'Gambar berikutnya',
                  Icons.chevron_right,
                  () => gallery.nextPage(
                    duration: Duration.zero,
                    curve: Curves.linear,
                  ),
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
              rupiah(price),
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
          sectionTitle(context, 'Pilih varian'),
          if (p.variants.isEmpty)
            const Text('Standar • tanpa varian')
          else
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: p.variants
                  .map(
                    (v) => target(
                      'product_${p.id}_variant_${v.id}',
                      ChoiceChip(
                        label: Text(
                          '${v.label} • ${rupiah(v.price)}${v.stock == 0 ? ' • habis' : ''}',
                        ),
                        selected: variant == v.id,
                        onSelected: (_) => setState(() {
                          variant = v.id;
                          quantity = 1;
                        }),
                      ),
                    ),
                  )
                  .toList(),
            ),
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
                onChanged: (n) {
                  if (n <= stock) {
                    setState(() => quantity = n);
                  } else {
                    toast(context, 'Jumlah melebihi stok.');
                  }
                },
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 10,
            children: [
              ActionButton(
                id: 'product_${p.id}_add_cart_button',
                label: 'Tambah keranjang',
                action: stock == 0
                    ? null
                    : () async {
                        await controller(ref).addCart(p.id, variant, quantity);
                        if (context.mounted) {
                          toast(context, 'Ditambahkan ke keranjang.');
                        }
                      },
              ),
              ActionButton(
                id: 'product_${p.id}_buy_now_button',
                label: 'Beli sekarang',
                outlined: true,
                action: stock == 0
                    ? null
                    : () async {
                        if (!await ensureLogin(context, ref)) return;
                        await controller(ref).buyNow(p.id, variant, quantity);
                        if (context.mounted) {
                          await open(context, const CheckoutPage());
                        }
                      },
              ),
              ActionButton(
                id: 'product_${p.id}_wishlist_button',
                label: s.user?.wishlist.contains(p.id) == true
                    ? 'Hapus wishlist'
                    : 'Simpan wishlist',
                outlined: true,
                action: () async {
                  if (await ensureLogin(context, ref)) {
                    await controller(ref).wishlist(p.id);
                  }
                },
              ),
            ],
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
                leading: const CircleAvatar(
                  backgroundColor: Color(0xFFE1EEE7),
                  child: Icon(Icons.storefront, color: accent),
                ),
                title: Text(s.store(p.storeId).name),
                subtitle: Text(s.store(p.storeId).city),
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

class WishlistPage extends ConsumerWidget {
  const WishlistPage({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(shopProvider),
        products = s.products
            .where((p) => s.user?.wishlist.contains(p.id) == true)
            .toList();
    return PageFrame(
      title: 'Wishlist',
      child: products.isEmpty
          ? const EmptyState(
              'Simpan yang kamu suka',
              'Tambahkan produk dari halaman detail.',
            )
          : ListView(
              padding: const EdgeInsets.all(20),
              children: products
                  .map(
                    (p) => target(
                      'wishlist_${p.id}_item',
                      ListTile(
                        title: Text(p.name),
                        onTap: () => open(context, ProductPage(p.id)),
                        trailing: iconAction(
                          'wishlist_${p.id}_remove_button',
                          'Hapus dari wishlist',
                          Icons.favorite,
                          () => perform(
                            context,
                            () => controller(ref).wishlist(p.id),
                          ),
                        ),
                      ),
                    ),
                  )
                  .toList(),
            ),
    );
  }
}

class VoucherPage extends ConsumerWidget {
  const VoucherPage({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) => PageFrame(
    title: 'Voucher demo',
    child: ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const Text(
          'Satu voucher untuk setiap checkout. Masukkan kode saat checkout.',
        ),
        const SizedBox(height: 20),
        ...ref
            .watch(shopProvider)
            .vouchers
            .map(
              (v) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Surface(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        v.code,
                        style: const TextStyle(
                          color: accent,
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        '${v.type == 'percent'
                            ? 'Potongan ${v.value}%'
                            : v.type == 'shipping'
                            ? 'Gratis ongkir'
                            : rupiah(v.value)} • Min. ${rupiah(v.minimum)}',
                      ),
                      Text(
                        'Maks. ${v.maximum == null ? 'tanpa batas' : rupiah(v.maximum!)}\n${stamp(v.starts)} – ${stamp(v.ends)}',
                        style: const TextStyle(color: muted, fontSize: 12),
                      ),
                    ],
                  ),
                ),
              ),
            ),
      ],
    ),
  );
}
