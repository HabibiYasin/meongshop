import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/models.dart';
import '../domain/rules.dart';
import '../state/shop_controller.dart';
import 'common.dart';
import 'account.dart';
import 'catalog.dart';
import 'orders.dart';

class CartPage extends ConsumerWidget {
  const CartPage({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(shopProvider), cart = s.cart;
    final total = cart
        .where((l) => l.selected)
        .fold(
          0,
          (v, l) =>
              v + s.product(l.productId).priceFor(l.variantId) * l.quantity,
        );
    final stores = cart.map((l) => s.product(l.productId).storeId).toSet();
    return PageFrame(
      title: 'Keranjang belanja',
      child: cart.isEmpty
          ? EmptyState(
              'Masih ada ruang di sini',
              'Pilih barang favoritmu untuk mulai berbelanja.',
              action: ActionButton(
                id: 'cart_browse_button',
                label: 'Jelajahi produk',
                action: () async {
                  await open(context, const CatalogPage());
                },
              ),
            )
          : Column(
              children: [
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.all(20),
                    children: [
                      if (s.user == null)
                        const Padding(
                          padding: EdgeInsets.only(bottom: 12),
                          child: Text(
                            'Keranjang tamu • masuk sebelum checkout.',
                            style: TextStyle(color: muted),
                          ),
                        ),
                      target(
                        'cart_select_all_checkbox',
                        CheckboxListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('Pilih semua'),
                          value: cart.every((l) => l.selected),
                          onChanged: (v) => perform(
                            context,
                            () => controller(ref).cartSelectAll(v!),
                          ),
                        ),
                      ),
                      ...stores.map(
                        (storeId) => Padding(
                          padding: const EdgeInsets.only(bottom: 16),
                          child: Surface(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                target(
                                  'cart_store_${storeId}_button',
                                  TextButton.icon(
                                    onPressed: () =>
                                        open(context, StorePage(storeId)),
                                    icon: const Icon(
                                      Icons.storefront,
                                      size: 18,
                                    ),
                                    label: Text(s.store(storeId).name),
                                  ),
                                ),
                                ...cart
                                    .where(
                                      (l) =>
                                          s.product(l.productId).storeId ==
                                          storeId,
                                    )
                                    .map((l) {
                                      final p = s.product(l.productId);
                                      return Padding(
                                        padding: const EdgeInsets.only(top: 12),
                                        child: Column(
                                          children: [
                                            Row(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                target(
                                                  'cart_${l.id}_selected_checkbox',
                                                  Checkbox(
                                                    semanticLabel:
                                                        'Pilih ${p.name}, ${p.variant(l.variantId)?.label ?? 'Standar'}',
                                                    value: l.selected,
                                                    onChanged: (v) => perform(
                                                      context,
                                                      () => controller(ref)
                                                          .cartSelect(l.id, v!),
                                                    ),
                                                  ),
                                                ),
                                                ClipRRect(
                                                  borderRadius:
                                                      BorderRadius.circular(10),
                                                  child: SizedBox(
                                                    width: 62,
                                                    height: 70,
                                                    child: ProductImage(
                                                      p.images.firstOrNull,
                                                    ),
                                                  ),
                                                ),
                                                const SizedBox(width: 10),
                                                Expanded(
                                                  child: Column(
                                                    crossAxisAlignment:
                                                        CrossAxisAlignment
                                                            .start,
                                                    children: [
                                                      Text(
                                                        p.name,
                                                        style: const TextStyle(
                                                          fontWeight:
                                                              FontWeight.w600,
                                                        ),
                                                      ),
                                                      Text(
                                                        p
                                                                .variant(
                                                                  l.variantId,
                                                                )
                                                                ?.label ??
                                                            'Standar',
                                                        style: const TextStyle(
                                                          fontSize: 12,
                                                          color: muted,
                                                        ),
                                                      ),
                                                      const SizedBox(height: 6),
                                                      Text(
                                                        rupiah(
                                                          p.priceFor(
                                                            l.variantId,
                                                          ),
                                                        ),
                                                        style: const TextStyle(
                                                          fontWeight:
                                                              FontWeight.w700,
                                                          color: accent,
                                                        ),
                                                      ),
                                                      Text(
                                                        'Stok: ${p.stockFor(l.variantId)}',
                                                        style: const TextStyle(
                                                          fontSize: 11,
                                                          color: muted,
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                              ],
                                            ),
                                            Row(
                                              mainAxisAlignment:
                                                  MainAxisAlignment
                                                      .spaceBetween,
                                              children: [
                                                iconAction(
                                                  'cart_${l.id}_remove_button',
                                                  'Hapus barang',
                                                  Icons.delete_outline,
                                                  () => perform(
                                                    context,
                                                    () =>
                                                        controller(ref)
                                                            .removeCart(l.id),
                                                  ),
                                                ),
                                                Quantity(
                                                  id: 'cart_${l.id}_quantity',
                                                  value: l.quantity,
                                                  onChanged: (n) => perform(
                                                    context,
                                                    () => controller(ref)
                                                        .cartQuantity(l.id, n),
                                                  ),
                                                ),
                                              ],
                                            ),
                                            const Divider(height: 14),
                                          ],
                                        ),
                                      );
                                    }),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SessionNotice(),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    border: Border(top: BorderSide(color: Color(0xFFE4EBE5))),
                  ),
                  child: SafeArea(
                    top: false,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        target(
                          'cart_selected_total',
                          amountRow('Subtotal terpilih', total, bold: true),
                        ),
                        const SizedBox(height: 10),
                        ActionButton(
                          id: 'cart_checkout_button',
                          label:
                              'Lanjut checkout (${cart.where((l) => l.selected).length})',
                          action: cart.any((l) => l.selected)
                              ? () async {
                                  if (await ensureLogin(context, ref) &&
                                      context.mounted) {
                                    await open(context, const CheckoutPage());
                                  }
                                }
                              : null,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}

class CheckoutPage extends ConsumerStatefulWidget {
  const CheckoutPage({super.key});
  @override
  ConsumerState<CheckoutPage> createState() => _CheckoutPageState();
}

class _CheckoutPageState extends ConsumerState<CheckoutPage> {
  String? addressId;
  String shipping = 'regular', voucher = '';
  PaymentMethod method = PaymentMethod.balance;
  final voucherInput = TextEditingController();
  final notes = <String, TextEditingController>{};
  final requestId = 'request-${DateTime.now().microsecondsSinceEpoch}';
  String? voucherError, submitError;
  bool completed = false;
  @override
  void initState() {
    super.initState();
    addressId = ref.read(shopProvider).user?.primaryAddress;
  }

  @override
  void dispose() {
    voucherInput.dispose();
    for (final c in notes.values) {
      c.dispose();
    }
    super.dispose();
  }

  Address? selectedAddress(ShopState state) =>
      state.user?.addresses.where((a) => a.id == addressId).firstOrNull;

  (Quote?, String?) quoteWithoutVoucher(ShopState state, Address? address) {
    if (address == null) {
      return (null, 'Pilih alamat pengiriman terlebih dahulu.');
    }
    try {
      return (Quote.calculate(state, address, shipping, ''), null);
    } on ShopException catch (e) {
      return (null, e.message);
    }
  }

  void applyVoucher(String input) {
    FocusScope.of(context).unfocus();
    final code = input.trim().toUpperCase();
    final state = ref.read(shopProvider);
    String? error;
    try {
      final candidate = Rules.voucherForCode(state, code);
      if (candidate != null) {
        final (base, _) = quoteWithoutVoucher(state, selectedAddress(state));
        error = Rules.voucherUnavailableReason(
          candidate,
          now: state.lab.now,
          isVip: state.user?.isVip ?? false,
          subtotal: base?.subtotal,
        );
      }
    } on ShopException catch (e) {
      error = e.message;
    }
    setState(() {
      if (error == null) voucher = code;
      voucherInput.text = code;
      voucherError = error;
      submitError = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(shopProvider), user = s.user;
    if (user == null) {
      return const PageFrame(
        title: 'Checkout',
        child: EmptyState('Masuk terlebih dahulu', 'Sesi akun sudah berakhir.'),
      );
    }
    final address = selectedAddress(s);
    final (baseQuote, quoteError) = quoteWithoutVoucher(s, address);
    var quote = baseQuote;
    var voucherMessage = voucherError;
    if (baseQuote != null && voucher.isNotEmpty) {
      try {
        quote = baseQuote.withVoucher(s, voucher);
      } on ShopException catch (e) {
        voucherMessage ??= e.message;
      }
    }
    final groups = s.cart
        .where((l) => l.selected)
        .map((l) => s.product(l.productId).storeId)
        .toSet();
    return PageFrame(
      title: 'Checkout',
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Text(
            'Satu langkah lagi.',
            style: TextStyle(
              fontSize: 25,
              color: ink,
              fontWeight: FontWeight.w800,
            ),
          ),
          sectionTitle(context, 'Alamat pengiriman'),
          Surface(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (address != null)
                  target(
                    'checkout_selected_address',
                    Text(address.label, style: const TextStyle(height: 1.6)),
                  )
                else
                  const Text('Belum ada alamat yang dipilih.'),
                const SizedBox(height: 12),
                ActionButton(
                  id: 'checkout_address_button',
                  label: address == null
                      ? 'Tambah / pilih alamat'
                      : 'Ganti alamat',
                  outlined: true,
                  action: () async {
                    final id = await open<String>(
                      context,
                      const AddressesPage(select: true),
                    );
                    if (mounted && id != null) setState(() => addressId = id);
                  },
                ),
              ],
            ),
          ),
          sectionTitle(context, 'Barang & pengiriman'),
          ...groups.map((storeId) {
            notes.putIfAbsent(storeId, TextEditingController.new);
            return Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: Surface(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      s.store(storeId).name,
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 12),
                    ...s.cart
                        .where(
                          (l) =>
                              l.selected &&
                              s.product(l.productId).storeId == storeId,
                        )
                        .map((l) {
                          final p = s.product(l.productId);
                          final variant =
                              p.variant(l.variantId)?.label ?? 'Standar';
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: Row(
                              children: [
                                SizedBox.square(
                                  dimension: 48,
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(8),
                                    child: ProductImage(p.images.firstOrNull),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        p.name,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      const SizedBox(height: 4),
                                      DefaultTextStyle.merge(
                                        style: const TextStyle(
                                          color: muted,
                                          fontSize: 12,
                                        ),
                                        child: Row(
                                          children: [
                                            Flexible(
                                              child: Text(
                                                variant,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            ),
                                            Text(' × ${l.quantity}'),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        rupiah(
                                          p.priceFor(l.variantId) * l.quantity,
                                        ),
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          );
                        }),
                    Input(
                      id: 'checkout_${storeId}_note_input',
                      label: 'Catatan untuk toko (opsional)',
                      controller: notes[storeId]!,
                    ),
                  ],
                ),
              ),
            );
          }),
          target(
            'checkout_shipping_input',
            DropdownButtonFormField<String>(
              isExpanded: true,
              initialValue: shipping,
              decoration: const InputDecoration(
                labelText: 'Layanan pengiriman',
              ),
              items: const [
                DropdownMenuItem(
                  value: 'regular',
                  child: Text('Reguler • 2–4 hari'),
                ),
                DropdownMenuItem(
                  value: 'express',
                  child: Text('Ekspres • 1 hari'),
                ),
              ],
              onChanged: (v) => setState(() => shipping = v!),
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Per toko: satu kota Rp10.000, beda kota Rp18.000. Ekspres +Rp12.000 per toko.',
            style: TextStyle(color: muted, fontSize: 12, height: 1.5),
          ),
          sectionTitle(context, 'Pakai voucher'),
          if (voucherMessage != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Semantics(
                identifier: 'checkout_voucher_error',
                liveRegion: true,
                child: Text(
                  voucherMessage,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ),
            ),
          Input(
            id: 'checkout_voucher_input',
            label: 'Kode voucher',
            controller: voucherInput,
            onChanged: (_) {
              if (voucherError != null) setState(() => voucherError = null);
            },
          ),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ActionButton(
                id: 'checkout_apply_voucher_button',
                label: 'Terapkan',
                outlined: true,
                action: () async => applyVoucher(voucherInput.text),
              ),
              ActionButton(
                id: 'checkout_remove_voucher_button',
                label: 'Hapus voucher',
                outlined: true,
                action: () async => applyVoucher(''),
              ),
              ActionButton(
                id: 'checkout_list_vouchers_button',
                label: 'Lihat voucher',
                outlined: true,
                action: () async {
                  FocusScope.of(context).unfocus();
                  final code = await open<String>(
                    context,
                    VoucherPage.forCheckout(
                      addressId: addressId,
                      shipping: shipping,
                    ),
                  );
                  if (mounted && code != null) applyVoucher(code);
                },
              ),
            ],
          ),
          if (quote?.voucher != null)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: target(
                'checkout_active_voucher',
                Text(
                  'Kode aktif: ${quote!.voucher!.code}',
                  style: const TextStyle(color: accent),
                ),
              ),
            ),
          sectionTitle(context, 'Pembayaran'),
          target(
            'checkout_payment_input',
            DropdownButtonFormField<PaymentMethod>(
              initialValue: method,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Metode pembayaran'),
              items: PaymentMethod.values
                  .map(
                    (m) => DropdownMenuItem(
                      value: m,
                      child: target(
                        'payment_method_${m.name}_option',
                        Text(methodLabel(m)),
                      ),
                    ),
                  )
                  .toList(),
              onChanged: (v) => setState(() => method = v!),
            ),
          ),
          const SizedBox(height: 8),
          if (method == PaymentMethod.balance)
            target(
              'checkout_balance_amount',
              Text(
                'Saldo tersedia ${rupiah(user.balance)}',
                style: TextStyle(
                  color: quote != null && user.balance < quote.total
                      ? Theme.of(context).colorScheme.error
                      : muted,
                ),
              ),
            )
          else if (method != PaymentMethod.cod)
            const Text(
              'Pesanan kedaluwarsa setelah 30 menit jika belum lunas.',
              style: TextStyle(color: muted, fontSize: 12, height: 1.5),
            ),
          sectionTitle(context, 'Ringkasan belanja'),
          if (quote != null)
            Surface(
              child: Column(
                children: [
                  amountRow('Subtotal produk', quote.subtotal),
                  amountRow('Ongkir (${groups.length} toko)', quote.delivery),
                  amountRow('Diskon', -quote.discount),
                  const Divider(),
                  target(
                    'checkout_final_total',
                    amountRow('Total pembayaran', quote.total, bold: true),
                  ),
                ],
              ),
            ),
          if (quoteError != null)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 14),
              child: target(
                'checkout_validation_error',
                Text(quoteError, style: const TextStyle(color: Colors.red)),
              ),
            ),
          if (submitError != null)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 14),
              child: target(
                'checkout_submit_error',
                Text(submitError!, style: const TextStyle(color: Colors.red)),
              ),
            ),
          const SizedBox(height: 18),
          ActionButton(
            id: 'checkout_submit_button',
            label: submitError == null
                ? 'Buat pesanan'
                : 'Coba buat pesanan lagi',
            action: quote == null || completed
                ? null
                : () async {
                    setState(() => submitError = null);
                    final orderQuote = quote!;
                    try {
                      final ids = await controller(ref).checkout(
                        requestId: requestId,
                        addressId: address!.id,
                        shipping: shipping,
                        voucher: orderQuote.voucher?.code ?? '',
                        method: method,
                        notes: notes.map((k, v) => MapEntry(k, v.text)),
                        expectedTotal: orderQuote.total,
                      );
                      completed = true;
                      if (context.mounted) {
                        toast(context, 'Pesanan berhasil dibuat.');
                        Navigator.of(context).pushReplacement(
                          MaterialPageRoute(
                            builder: (_) => ids.length == 1
                                ? OrderPage(ids.single)
                                : OrdersPage(
                                    checkoutId: ref
                                        .read(shopProvider)
                                        .orders
                                        .firstWhere((o) => o.id == ids.first)
                                        .checkoutId,
                                  ),
                          ),
                        );
                      }
                    } catch (e) {
                      if (mounted) setState(() => submitError = e.toString());
                    }
                  },
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}
