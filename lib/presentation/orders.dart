import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/models.dart';
import '../state/shop_controller.dart';
import 'common.dart';
import 'account.dart';
import 'cart_checkout.dart';
import 'test_lab.dart';

class OrdersPage extends ConsumerStatefulWidget {
  final String? checkoutId;
  final OrderGroup? initialGroup;
  const OrdersPage({super.key, this.checkoutId, this.initialGroup});
  @override
  ConsumerState<OrdersPage> createState() => _OrdersPageState();
}

class _OrdersPageState extends ConsumerState<OrdersPage> {
  late OrderGroup? filter = widget.initialGroup;
  @override
  Widget build(BuildContext context) {
    final s = ref.watch(shopProvider),
        orders = s.orders
            .where(
              (o) =>
                  o.userId == s.user?.id &&
                  (widget.checkoutId == null ||
                      o.checkoutId == widget.checkoutId) &&
                  (filter == null || o.group == filter),
            )
            .toList();
    return PageFrame(
      title: widget.checkoutId == null ? 'Pesanan saya' : 'Checkout berhasil',
      actions: [
        iconAction(
          'orders_refresh_button',
          'Perbarui status pesanan',
          Icons.refresh,
          () => perform(context, () => controller(ref).tick()),
        ),
      ],
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(20),
            child: target(
              'orders_status_filter',
              DropdownButtonFormField<String>(
                initialValue: filter?.name ?? 'all',
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Status pesanan'),
                items: [
                  const DropdownMenuItem(
                    value: 'all',
                    child: Text('Semua status'),
                  ),
                  ...OrderGroup.values.map(
                    (v) =>
                        DropdownMenuItem(value: v.name, child: Text(v.label)),
                  ),
                ],
                onChanged: (v) => setState(
                  () =>
                      filter = v == 'all' ? null : OrderGroup.values.byName(v!),
                ),
              ),
            ),
          ),
          if (widget.checkoutId != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Text(
                'Referensi bersama: ${widget.checkoutId}\nPembayaran dilakukan per pesanan toko.',
                style: const TextStyle(color: muted),
              ),
            ),
          Expanded(
            child: orders.isEmpty
                ? const EmptyState(
                    'Belum ada pesanan di sini',
                    'Pesanan dari akun ini akan tampil setelah checkout.',
                    icon: Icons.receipt_long_outlined,
                  )
                : ListView(
                    padding: const EdgeInsets.all(20),
                    children: orders
                        .map(
                          (o) => Padding(
                            padding: const EdgeInsets.only(bottom: 14),
                            child: target(
                              'order_${o.id}_card',
                              InkWell(
                                borderRadius: BorderRadius.circular(18),
                                onTap: () => open(context, OrderPage(o.id)),
                                child: Surface(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Expanded(
                                            child: Text(
                                              o.storeName,
                                              style: const TextStyle(
                                                fontWeight: FontWeight.w800,
                                              ),
                                            ),
                                          ),
                                          Text(
                                            o.statusLabel,
                                            style: const TextStyle(
                                              color: accent,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 12),
                                      Text(
                                        o.lines
                                            .map(
                                              (l) =>
                                                  '${l.name} × ${l.quantity}',
                                            )
                                            .join('\n'),
                                        style: const TextStyle(height: 1.6),
                                      ),
                                      const SizedBox(height: 12),
                                      Text(
                                        paymentLabel(o.payment),
                                        style: const TextStyle(
                                          color: muted,
                                          fontSize: 12,
                                        ),
                                      ),
                                      amountRow('Total', o.total, bold: true),
                                      Text(
                                        '${o.id} • ${stamp(o.created)}',
                                        style: const TextStyle(
                                          color: muted,
                                          fontSize: 11,
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      const Text(
                                        'Lihat detail →',
                                        style: TextStyle(
                                          color: accent,
                                          fontWeight: FontWeight.w600,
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
      ),
    );
  }
}

class OrderPage extends ConsumerWidget {
  final String id;
  const OrderPage(this.id, {super.key});

  Future<void> openReturnDialog(BuildContext context, WidgetRef ref) async {
    ReturnReason? selected;
    final reason = await showDialog<ReturnReason>(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Ajukan Pengembalian'),
          content: SingleChildScrollView(
            child: RadioGroup<ReturnReason>(
              groupValue: selected,
              onChanged: (value) => setDialogState(() => selected = value),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (final reason in ReturnReason.values)
                    target(
                      'return_reason_${reason.name}_option',
                      RadioListTile<ReturnReason>(
                        contentPadding: EdgeInsets.zero,
                        value: reason,
                        title: Text(reason.label),
                      ),
                    ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Batal'),
            ),
            target(
              'return_submit_button',
              FilledButton(
                onPressed: selected == null
                    ? null
                    : () => Navigator.pop(context, selected),
                child: const Text('Ajukan'),
              ),
            ),
          ],
        ),
      ),
    );
    if (reason != null && context.mounted) {
      await perform(
        context,
        () => controller(ref).requestReturn(id, reason),
        success: 'Pengajuan pengembalian dikirim.',
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(shopProvider),
        o = s.orders
            .where((o) => o.id == id && o.userId == s.user?.id)
            .firstOrNull;
    if (o == null) {
      return const PageFrame(
        title: 'Detail pesanan',
        child: EmptyState(
          'Pesanan tidak tersedia',
          'Masuk ke akun pemilik pesanan.',
        ),
      );
    }
    return PageFrame(
      title: 'Detail pesanan',
      actions: [
        iconAction(
          'order_${o.id}_refresh_button',
          'Perbarui status',
          Icons.refresh,
          () => perform(context, () => controller(ref).tick()),
        ),
      ],
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Surface(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                target(
                  'order_${o.id}_fulfillment_status',
                  Text(
                    o.statusLabel,
                    style: const TextStyle(
                      color: accent,
                      fontWeight: FontWeight.w800,
                      fontSize: 25,
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                target(
                  'order_${o.id}_payment_status',
                  Text(paymentLabel(o.payment)),
                ),
                const SizedBox(height: 12),
                Text(
                  '${o.id}\nCheckout: ${o.checkoutId}\n${stamp(o.created)}',
                  style: const TextStyle(
                    color: muted,
                    fontSize: 12,
                    height: 1.6,
                  ),
                ),
              ],
            ),
          ),
          if (o.status == Fulfillment.unpaid) ...[
            sectionTitle(context, 'Selesaikan pembayaran'),
            Surface(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    '${methodLabel(o.method)} • SIMULASI',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Batas pembayaran: ${stamp(o.expires)}\nTidak ada transaksi nyata. Pilih hasil untuk latihan.',
                    style: const TextStyle(
                      color: muted,
                      fontSize: 12,
                      height: 1.6,
                    ),
                  ),
                  const SizedBox(height: 16),
                  target(
                    'payment_next_result_input',
                    DropdownButtonFormField<PaymentResult>(
                      isExpanded: true,
                      key: ValueKey(s.lab.nextPayment),
                      initialValue: s.lab.nextPayment,
                      decoration: const InputDecoration(
                        labelText: 'Hasil simulasi berikutnya',
                      ),
                      items: PaymentResult.values
                          .map(
                            (r) => DropdownMenuItem(
                              value: r,
                              child: target(
                                'payment_result_${r.name}_option',
                                Text(switch (r) {
                                  PaymentResult.success => 'Berhasil',
                                  PaymentResult.failed => 'Gagal',
                                  PaymentResult.pending => 'Pending',
                                  PaymentResult.expired => 'Kedaluwarsa',
                                }),
                              ),
                            ),
                          )
                          .toList(),
                      onChanged: (v) => perform(
                        context,
                        () =>
                            controller(ref).lab((s) => s.lab.nextPayment = v!),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  ActionButton(
                    id: 'order_${o.id}_pay_button',
                    label:
                        o.payment == PaymentState.failed ||
                            o.payment == PaymentState.pending
                        ? 'Coba pembayaran lagi'
                        : 'Simulasikan pembayaran',
                    action: () async {
                      await controller(ref).pay(o.id);
                      if (context.mounted) {
                        toast(
                          context,
                          paymentLabel(
                            ref
                                .read(shopProvider)
                                .orders
                                .firstWhere((v) => v.id == o.id)
                                .payment,
                          ),
                        );
                      }
                    },
                  ),
                ],
              ),
            ),
          ],
          sectionTitle(context, o.storeName),
          ...o.lines.map(
            (l) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Surface(
                child: Column(
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(
                          width: 65,
                          height: 70,
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: ProductImage(l.image),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                l.name,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              Text(
                                '${l.variantLabel}\n${l.quantity} × ${rupiah(l.price)}',
                                style: const TextStyle(
                                  color: muted,
                                  height: 1.6,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    if (o.status == Fulfillment.completed) ...[
                      const SizedBox(height: 12),
                      if (s.reviews.any(
                        (r) => r.orderId == o.id && r.lineId == l.id,
                      ))
                        target(
                          'order_${o.id}_${l.id}_reviewed',
                          const Text(
                            'Ulasan tersimpan ✓',
                            style: TextStyle(color: accent),
                          ),
                        )
                      else
                        ActionButton(
                          id: 'order_${o.id}_${l.id}_review_button',
                          label: 'Tulis ulasan',
                          outlined: true,
                          action: () async {
                            await open(
                              context,
                              ReviewPage(orderId: o.id, line: l),
                            );
                          },
                        ),
                    ],
                  ],
                ),
              ),
            ),
          ),
          sectionTitle(context, 'Pengiriman'),
          Surface(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(o.address.label, style: const TextStyle(height: 1.6)),
                const SizedBox(height: 10),
                Text(
                  o.shipping == 'express' ? 'Ekspres' : 'Reguler',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                if (o.note.isNotEmpty) Text('Catatan toko: ${o.note}'),
              ],
            ),
          ),
          sectionTitle(context, 'Rincian pembayaran'),
          Surface(
            child: Column(
              children: [
                amountRow('Subtotal', o.subtotal),
                amountRow('Ongkir', o.shippingCost),
                amountRow(
                  'Diskon${o.voucherCode.isEmpty ? '' : ' (${o.voucherCode})'}',
                  -o.discount,
                ),
                const Divider(),
                amountRow('Total', o.total, bold: true),
                Text(
                  '${methodLabel(o.method)} • ${paymentLabel(o.payment)}',
                  style: const TextStyle(color: muted, fontSize: 12),
                ),
                if (o.payment == PaymentState.refunded &&
                    o.method == PaymentMethod.balance)
                  Text('${rupiah(o.total)} dikembalikan ke Saldo.'),
              ],
            ),
          ),
          if (o.returnReason != null) ...[
            sectionTitle(context, 'Pengembalian'),
            Surface(
              child: target(
                'order_${o.id}_return_reason',
                Text(o.returnReason!.label),
              ),
            ),
          ],
          const SizedBox(height: 20),
          Wrap(
            spacing: 8,
            runSpacing: 10,
            children: [
              if (o.status == Fulfillment.unpaid ||
                  o.status == Fulfillment.processing)
                ActionButton(
                  id: 'order_${o.id}_cancel_button',
                  label: 'Batalkan pesanan',
                  outlined: true,
                  action: () async {
                    if (await confirmAction(
                      context,
                      'Batalkan pesanan?',
                      'Stok akan dilepaskan. Pembayaran lunas mendapat pengembalian simulasi.',
                      'order_cancel_confirm_button',
                    )) {
                      await controller(ref)
                          .transition(o.id, Fulfillment.cancelled);
                    }
                  },
                ),
              if (o.status == Fulfillment.shipped ||
                  o.status == Fulfillment.delivered)
                ActionButton(
                  id: 'order_${o.id}_complete_button',
                  label: 'Pesanan diterima',
                  action: () =>
                      controller(ref).transition(o.id, Fulfillment.completed),
                ),
              if (o.status == Fulfillment.delivered)
                target(
                  'order_${o.id}_return_button',
                  OutlinedButton(
                    onPressed: () => openReturnDialog(context, ref),
                    child: const Text('Ajukan Pengembalian'),
                  ),
                ),
              ActionButton(
                id: 'order_${o.id}_reorder_button',
                label: 'Beli lagi',
                outlined: true,
                action: () async {
                  await controller(ref).reorder(o.id);
                  if (context.mounted) {
                    toast(
                      context,
                      'Ditambahkan menggunakan harga dan stok terkini.',
                    );
                    await open(context, const CartPage());
                  }
                },
              ),
              if (demoMode &&
                  (o.status == Fulfillment.processing ||
                      o.status == Fulfillment.dispatching ||
                      o.status == Fulfillment.shipped ||
                      o.status == Fulfillment.returnRequested))
                ActionButton(
                  id: 'order_${o.id}_lab_button',
                  label: o.status == Fulfillment.returnRequested
                      ? 'Simulasikan persetujuan di Test Lab'
                      : 'Simulasikan pengiriman di Test Lab',
                  outlined: true,
                  action: () async {
                    await open(
                      context,
                      TestLabPage(
                        orderId: o.id,
                        initialStatus: o.status == Fulfillment.returnRequested
                            ? Fulfillment.returned
                            : Fulfillment.shipped,
                      ),
                    );
                  },
                ),
            ],
          ),
          const SessionNotice(),
        ],
      ),
    );
  }
}

class ReviewPage extends ConsumerStatefulWidget {
  final String orderId;
  final OrderLine line;
  const ReviewPage({super.key, required this.orderId, required this.line});
  @override
  ConsumerState<ReviewPage> createState() => _ReviewPageState();
}

class _ReviewPageState extends ConsumerState<ReviewPage> {
  int rating = 5;
  final comment = TextEditingController();
  @override
  void dispose() {
    comment.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PageFrame(
    title: 'Bagikan pengalamanmu',
    child: ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text(widget.line.name, style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 20),
        Wrap(
          spacing: 8,
          children: List.generate(
            5,
            (i) => target(
              'review_rating_${i + 1}_button',
              ChoiceChip(
                label: Text('${i + 1} ★'),
                selected: rating == i + 1,
                onSelected: (_) => setState(() => rating = i + 1),
              ),
            ),
          ),
        ),
        const SizedBox(height: 20),
        Input(
          id: 'review_comment_input',
          label: 'Komentar ulasan',
          controller: comment,
          lines: 4,
        ),
        ActionButton(
          id: 'review_submit_button',
          label: 'Simpan ulasan',
          action: () async {
            await controller(ref)
                .review(widget.orderId, widget.line.id, rating, comment.text);
            if (context.mounted) {
              toast(context, 'Terima kasih. Ulasan tersimpan.');
              Navigator.pop(context);
            }
          },
        ),
      ],
    ),
  );
}
