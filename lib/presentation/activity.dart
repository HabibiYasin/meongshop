import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/models.dart';
import '../state/shop_controller.dart';
import 'account.dart';
import 'catalog.dart';
import 'common.dart';
import 'orders.dart';

class ActivityPage extends ConsumerWidget {
  const ActivityPage({super.key});

  Future<void> openOrders(
    BuildContext context,
    WidgetRef ref, {
    OrderGroup? group,
  }) async {
    if (await ensureLogin(context, ref) && context.mounted) {
      await open(context, OrdersPage(initialGroup: group));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(shopProvider);
    final user = state.user;
    final wishlist = state.wishlistProducts.toList();
    final orderCounts = <OrderGroup, int>{};
    for (final order in state.orders.where((o) => o.userId == user?.id)) {
      orderCounts.update(order.group, (total) => total + 1, ifAbsent: () => 1);
    }
    return PageFrame(
      title: 'Aktivitas',
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
        children: [
          sectionTitle(
            context,
            'Pesanan saya',
            trailing: target(
              'activity_orders_button',
              TextButton(
                onPressed: () => openOrders(context, ref),
                child: const Text('Lihat semua'),
              ),
            ),
          ),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              for (final group in const [
                OrderGroup.unpaid,
                OrderGroup.packing,
                OrderGroup.shipping,
                OrderGroup.completed,
              ])
                target(
                  'activity_orders_${group.name}_button',
                  ActionChip(
                    label: Text('${group.label} (${orderCounts[group] ?? 0})'),
                    onPressed: () => openOrders(context, ref, group: group),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          sectionTitle(context, 'Wishlist'),
          if (user == null)
            ActionButton(
              id: 'activity_login_button',
              label: 'Masuk untuk melihat wishlist',
              outlined: true,
              action: () => open<void>(context, const LoginPage()),
            )
          else if (wishlist.isEmpty)
            const Text(
              'Belum ada produk di wishlist.',
              style: TextStyle(color: muted),
            )
          else
            Surface(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  for (final product in wishlist) WishlistItem(product),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
