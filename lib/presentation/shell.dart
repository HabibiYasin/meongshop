import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../state/shop_controller.dart';
import 'common.dart';
import 'catalog.dart';
import 'account.dart';
import 'cart_checkout.dart';

class ShopShell extends ConsumerStatefulWidget {
  const ShopShell({super.key});
  @override
  ConsumerState<ShopShell> createState() => _ShopShellState();
}

class _ShopShellState extends ConsumerState<ShopShell> {
  int tab = 0;
  @override
  Widget build(BuildContext context) {
    final count = ref.watch(
      shopProvider.select((s) => s.cart.fold(0, (n, l) => n + l.quantity)),
    );
    return Scaffold(
      body: IndexedStack(
        index: tab,
        children: const [
          CatalogPage(home: true),
          CategoryPage(),
          CartPage(),
          AccountPage(),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        animationDuration: ref.watch(shopProvider).lab.disableAnimations
            ? Duration.zero
            : const Duration(milliseconds: 250),
        selectedIndex: tab,
        onDestinationSelected: (i) => setState(() => tab = i),
        destinations: [
          NavigationDestination(
            icon: target('nav_home', const Icon(Icons.grid_view_rounded)),
            label: 'Beranda',
          ),
          NavigationDestination(
            icon: target('nav_categories', const Icon(Icons.category_outlined)),
            label: 'Kategori',
          ),
          NavigationDestination(
            icon: target(
              'nav_cart',
              Badge(
                isLabelVisible: count > 0,
                label: Text('$count'),
                child: const Icon(Icons.shopping_bag_outlined),
              ),
            ),
            label: 'Keranjang',
          ),
          NavigationDestination(
            icon: target('nav_account', const Icon(Icons.person_outline)),
            label: 'Akun',
          ),
        ],
      ),
    );
  }
}
