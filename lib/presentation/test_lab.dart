import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/models.dart';
import '../domain/rules.dart';
import '../state/shop_controller.dart';
import 'common.dart';
import 'account.dart';

class TestLabPage extends ConsumerStatefulWidget {
  final String? orderId;
  const TestLabPage({super.key, this.orderId});
  @override
  ConsumerState<TestLabPage> createState() => _TestLabPageState();
}

class _TestLabPageState extends ConsumerState<TestLabPage> {
  late final delay = TextEditingController(
        text: ref.read(shopProvider).lab.delayMs.toString(),
      ),
      clock = TextEditingController(
        text: ref.read(shopProvider).lab.simulatedTime?.toIso8601String() ?? '',
      );
  final stock = TextEditingController();
  String operation = 'catalog';
  String? productId, variantId;
  late String? orderId = widget.orderId;
  Fulfillment status = Fulfillment.shipped;
  @override
  void dispose() {
    for (final c in [delay, clock, stock]) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!demoMode) {
      return const PageFrame(
        title: 'Test Lab',
        child: EmptyState(
          'Mode pengujian dinonaktifkan',
          'Jalankan dengan DEMO_MODE=true.',
        ),
      );
    }
    final s = ref.watch(shopProvider), lab = s.lab;
    final product = s.products.where((p) => p.id == productId).firstOrNull;
    final orders = s.orders.where((o) => o.userId == s.user?.id).toList();
    return PageFrame(
      title: 'Test Lab',
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Text(
            'Kontrol sandbox',
            style: TextStyle(
              color: ink,
              fontSize: 26,
              fontWeight: FontWeight.w800,
            ),
          ),
          const Text(
            'Pengaturan deterministik untuk latihan manual dan automation.',
            style: TextStyle(color: muted),
          ),
          const SizedBox(height: 20),
          Surface(
            child: target(
              'lab_active_config',
              SelectableText(
                'Sesi: ${s.user?.email ?? 'tamu'}\nDelay: ${lab.delayMs} ms\nError sekali: ${lab.errorOperation ?? 'tidak ada'}\nPembayaran berikutnya: ${lab.nextPayment.name}\nWaktu: ${stamp(lab.now)} ${lab.simulatedTime == null ? '(perangkat)' : '(simulasi)'}\nAnimasi: ${lab.disableAnimations ? 'nonaktif' : 'aktif'}',
                style: const TextStyle(fontSize: 13, height: 1.7),
              ),
            ),
          ),
          sectionTitle(context, 'Layanan mock'),
          Input(
            id: 'lab_delay_input',
            label: 'Delay tetap (0–5000 ms)',
            controller: delay,
            type: TextInputType.number,
          ),
          ActionButton(
            id: 'lab_delay_save_button',
            label: 'Simpan delay',
            outlined: true,
            action: () async {
              final value = int.tryParse(delay.text);
              if (value == null || value < 0 || value > 5000) {
                throw ShopException('Delay harus 0–5000 ms.');
              }
              await controller(ref).lab((s) => s.lab.delayMs = value);
            },
          ),
          const SizedBox(height: 16),
          target(
            'lab_error_operation_input',
            DropdownButtonFormField<String>(
              isExpanded: true,
              initialValue: operation,
              decoration: const InputDecoration(
                labelText: 'Operasi error sekali',
              ),
              items: [
                'catalog',
                'checkout',
                'login',
                'register',
                'cart',
                'address',
                'payment',
                'order',
                'review',
                'wishlist',
                'profile',
              ].map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(),
              onChanged: (v) => setState(() => operation = v!),
            ),
          ),
          const SizedBox(height: 12),
          ActionButton(
            id: 'lab_trigger_error_button',
            label: 'Aktifkan error satu kali',
            outlined: true,
            action: () =>
                controller(ref).lab((s) => s.lab.errorOperation = operation),
          ),
          const SizedBox(height: 12),
          ActionButton(
            id: 'lab_clear_error_button',
            label: 'Hapus error tertunda',
            outlined: true,
            action: () =>
                controller(ref).lab((s) => s.lab.errorOperation = null),
          ),
          sectionTitle(context, 'Pembayaran berikutnya'),
          target(
            'lab_payment_result_input',
            DropdownButtonFormField<PaymentResult>(
              isExpanded: true,
              key: ValueKey(lab.nextPayment),
              initialValue: lab.nextPayment,
              decoration: const InputDecoration(labelText: 'Hasil simulasi'),
              items: PaymentResult.values
                  .map((r) => DropdownMenuItem(value: r, child: Text(r.name)))
                  .toList(),
              onChanged: (v) => perform(
                context,
                () => controller(ref).lab((s) => s.lab.nextPayment = v!),
              ),
            ),
          ),
          sectionTitle(context, 'Waktu & animasi'),
          Input(
            id: 'lab_clock_input',
            label: 'Waktu ISO 8601, contoh 2030-01-01T00:00:00Z',
            controller: clock,
          ),
          ActionButton(
            id: 'lab_clock_save_button',
            label: 'Gunakan waktu simulasi',
            outlined: true,
            action: () async {
              final value = DateTime.tryParse(clock.text);
              if (value == null) {
                throw ShopException('Format waktu tidak valid.');
              }
              await controller(ref)
                  .lab((s) => s.lab.simulatedTime = value.toUtc());
            },
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ActionButton(
                id: 'lab_clock_advance_button',
                label: 'Majukan 31 menit',
                outlined: true,
                action: () => controller(ref).lab(
                  (s) => s.lab.simulatedTime = s.lab.now.add(
                    const Duration(minutes: 31),
                  ),
                ),
              ),
              ActionButton(
                id: 'lab_clock_reset_button',
                label: 'Waktu perangkat',
                outlined: true,
                action: () async {
                  await controller(ref).lab((s) => s.lab.simulatedTime = null);
                  clock.clear();
                },
              ),
            ],
          ),
          target(
            'lab_disable_animations_switch',
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Nonaktifkan animasi'),
              value: lab.disableAnimations,
              onChanged: (v) => perform(
                context,
                () => controller(ref).lab((s) => s.lab.disableAnimations = v),
              ),
            ),
          ),
          sectionTitle(context, 'Atur stok tersedia'),
          target(
            'lab_stock_product_input',
            DropdownButtonFormField<String>(
              initialValue: productId,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Produk'),
              items: s.products
                  .map(
                    (p) => DropdownMenuItem(
                      value: p.id,
                      child: Text(p.name, overflow: TextOverflow.ellipsis),
                    ),
                  )
                  .toList(),
              onChanged: (v) => setState(() {
                productId = v;
                variantId = null;
                stock.clear();
              }),
            ),
          ),
          const SizedBox(height: 14),
          if (product?.variants.isNotEmpty == true) ...[
            target(
              'lab_stock_variant_input',
              DropdownButtonFormField<String>(
                key: ValueKey(productId),
                initialValue: variantId,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Varian'),
                items: product!.variants
                    .map(
                      (v) => DropdownMenuItem(
                        value: v.id,
                        child: Text('${v.label} • stok ${v.stock}'),
                      ),
                    )
                    .toList(),
                onChanged: (v) => setState(() => variantId = v),
              ),
            ),
            const SizedBox(height: 14),
          ],
          Input(
            id: 'lab_stock_quantity_input',
            label: 'Stok tersedia baru (0 atau lebih)',
            controller: stock,
            type: TextInputType.number,
          ),
          ActionButton(
            id: 'lab_stock_save_button',
            label: 'Terapkan stok',
            outlined: true,
            action: () async {
              final quantity = int.tryParse(stock.text);
              if (productId == null || quantity == null || quantity < 0) {
                throw ShopException('Pilih produk dan isi stok 0 atau lebih.');
              }
              if (product!.variants.isNotEmpty && variantId == null) {
                throw ShopException('Pilih varian.');
              }
              await controller(ref).lab((s) {
                final p = s.product(productId!);
                if (p.variants.isEmpty) {
                  p.baseStock = quantity;
                } else {
                  p.variant(variantId)!.stock = quantity;
                }
              });
              if (context.mounted) {
                toast(
                  context,
                  'Stok tersedia diperbarui. Reservasi aktif tetap dipertahankan.',
                );
              }
            },
          ),
          sectionTitle(context, 'Transisi pesanan'),
          if (orders.isEmpty)
            const Text(
              'Masuk dan buat pesanan untuk menguji transisi.',
              style: TextStyle(color: muted),
            )
          else ...[
            target(
              'lab_order_input',
              DropdownButtonFormField<String>(
                initialValue: orders.any((o) => o.id == orderId)
                    ? orderId
                    : null,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Pesanan akun aktif',
                ),
                items: orders
                    .map(
                      (o) => DropdownMenuItem(
                        value: o.id,
                        child: Text('${o.id} • ${fulfillmentLabel(o.status)}'),
                      ),
                    )
                    .toList(),
                onChanged: (v) => setState(() => orderId = v),
              ),
            ),
            const SizedBox(height: 14),
            target(
              'lab_order_status_input',
              DropdownButtonFormField<Fulfillment>(
                isExpanded: true,
                initialValue: status,
                decoration: const InputDecoration(labelText: 'Status tujuan'),
                items: Fulfillment.values
                    .map(
                      (v) => DropdownMenuItem(
                        value: v,
                        child: Text(fulfillmentLabel(v)),
                      ),
                    )
                    .toList(),
                onChanged: (v) => status = v!,
              ),
            ),
            const SizedBox(height: 12),
            ActionButton(
              id: 'lab_order_transition_button',
              label: 'Terapkan transisi',
              outlined: true,
              action: () async {
                if (orderId == null) throw ShopException('Pilih pesanan.');
                await controller(ref).transition(orderId!, status);
                if (context.mounted) {
                  toast(context, 'Status diperbarui sesuai aturan transisi.');
                }
              },
            ),
            const SizedBox(height: 8),
            const Text(
              'Belum bayar → diproses hanya melalui pembayaran berhasil. Diproses → dikirim → selesai. Pembatalan hanya sebelum dikirim.',
              style: TextStyle(color: muted, fontSize: 12, height: 1.6),
            ),
          ],
          sectionTitle(context, 'Reset sandbox'),
          ActionButton(
            id: 'lab_reset_session_button',
            label: 'Reset sesi login',
            outlined: true,
            action: () => controller(ref).lab((s) => s.sessionId = null),
          ),
          const SizedBox(height: 12),
          ActionButton(
            id: 'lab_reset_data_button',
            label: 'Reset seluruh data ke seed',
            action: () async {
              if (await confirmAction(
                context,
                'Reset seluruh data?',
                'Semua akun lokal, pesanan, stok, alamat, wishlist dan konfigurasi testing akan dihapus. Akun demo dan seed akan dipulihkan.',
                'lab_reset_confirm_button',
              )) {
                await controller(ref).reset();
                delay.text = '0';
                clock.clear();
                stock.clear();
                setState(() {
                  productId = null;
                  variantId = null;
                  orderId = null;
                  operation = 'catalog';
                });
                if (context.mounted) {
                  toast(context, 'Sandbox kembali ke kondisi awal.');
                }
              }
            },
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}
