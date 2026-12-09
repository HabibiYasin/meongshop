import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../state/shop_controller.dart';
import 'common.dart';
import 'catalog.dart';
import 'account.dart';
import 'activity.dart';
import 'test_lab.dart';

class ShopShell extends ConsumerStatefulWidget {
  const ShopShell({super.key});
  @override
  ConsumerState<ShopShell> createState() => _ShopShellState();
}

class _ShopShellState extends ConsumerState<ShopShell> {
  int tab = 0;
  @override
  Widget build(BuildContext context) {
    final disableAnimations = ref.watch(
      shopProvider.select((s) => s.lab.disableAnimations),
    );
    return Scaffold(
      body: IndexedStack(
        index: tab,
        children: const [
          CatalogPage(home: true),
          ActivityPage(),
          if (demoMode) TestLabPage(),
          AccountPage(),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        animationDuration: disableAnimations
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
            icon: target(
              'nav_activity',
              const Icon(Icons.receipt_long_outlined),
            ),
            label: 'Aktivitas',
          ),
          if (demoMode)
            NavigationDestination(
              icon: target('nav_test_lab', const Icon(Icons.science_outlined)),
              label: 'Test Lab',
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
