import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../state/shop_controller.dart';

const appName = 'Meongshop';

const ink = Color(0xFF163D38),
    accent = Color(0xFF167361),
    canvas = Color(0xFFF6F8F5),
    muted = Color(0xFF71817B);
const demoMode = bool.fromEnvironment('DEMO_MODE', defaultValue: true);
String rupiah(int value) =>
    'Rp${value.toString().replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+(?!\d))'), (m) => '${m[1]}.')}';
String stamp(DateTime value) => value.toLocal().toString().substring(0, 16);
Widget target(String id, Widget child) =>
    Semantics(identifier: id, child: child);
Future<T?> open<T>(BuildContext context, Widget page) =>
    Navigator.of(context).push<T>(MaterialPageRoute(builder: (_) => page));
void toast(BuildContext context, String message) {
  if (context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: target('app_notice', Text(message)),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
        showCloseIcon: true,
      ),
    );
  }
}

Future<bool> perform(
  BuildContext context,
  Future<void> Function() action, {
  String? success,
}) async {
  try {
    await action();
    if (context.mounted && success != null) toast(context, success);
    return true;
  } catch (e) {
    if (context.mounted) toast(context, e.toString());
    return false;
  }
}

class ActionButton extends StatefulWidget {
  final String id, label;
  final Future<void> Function()? action;
  final bool outlined;
  final IconData? icon;
  const ActionButton({
    super.key,
    required this.id,
    required this.label,
    this.action,
    this.outlined = false,
    this.icon,
  });
  @override
  State<ActionButton> createState() => _ActionButtonState();
}

class _ActionButtonState extends State<ActionButton> {
  bool busy = false;
  @override
  Widget build(BuildContext context) {
    final content = busy
        ? const SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(strokeWidth: 2),
          )
        : Text(widget.label, textAlign: TextAlign.center);
    final VoidCallback? action = widget.action == null || busy
        ? null
        : () async {
            setState(() => busy = true);
            await perform(context, widget.action!);
            if (mounted) setState(() => busy = false);
          };
    return target(
      widget.id,
      widget.outlined
          ? OutlinedButton(onPressed: action, child: content)
          : FilledButton(
              onPressed: action,
              child: widget.icon == null
                  ? content
                  : Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(widget.icon, size: 18),
                        const SizedBox(width: 8),
                        Flexible(child: content),
                      ],
                    ),
            ),
    );
  }
}

Widget iconAction(
  String id,
  String label,
  IconData icon,
  VoidCallback? action,
) =>
    target(id, IconButton(tooltip: label, onPressed: action, icon: Icon(icon)));

class Input extends StatelessWidget {
  final String id, label;
  final TextEditingController controller;
  final bool secret;
  final int lines;
  final TextInputType? type;
  final void Function(String)? onChanged;
  const Input({
    super.key,
    required this.id,
    required this.label,
    required this.controller,
    this.secret = false,
    this.lines = 1,
    this.type,
    this.onChanged,
  });
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: target(
      id,
      TextFormField(
        controller: controller,
        obscureText: secret,
        maxLines: lines,
        keyboardType: type,
        onChanged: onChanged,
        autocorrect: !secret,
        enableSuggestions: !secret,
        decoration: InputDecoration(
          labelText: label,
          alignLabelWithHint: lines > 1,
        ),
      ),
    ),
  );
}

class PageFrame extends StatelessWidget {
  final String title;
  final Widget child;
  final List<Widget>? actions;
  final Widget? bottomNavigationBar;
  const PageFrame({
    super.key,
    required this.title,
    required this.child,
    this.actions,
    this.bottomNavigationBar,
  });
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(title), actions: actions),
    body: SafeArea(child: child),
    bottomNavigationBar: bottomNavigationBar,
  );
}

class EmptyState extends StatelessWidget {
  final String title, message;
  final IconData icon;
  final Widget? action;
  const EmptyState(
    this.title,
    this.message, {
    super.key,
    this.icon = Icons.shopping_bag_outlined,
    this.action,
  });
  @override
  Widget build(BuildContext context) => Center(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircleAvatar(
            radius: 38,
            backgroundColor: const Color(0xFFE1EEE7),
            child: Icon(icon, color: accent, size: 36),
          ),
          const SizedBox(height: 20),
          Text(
            title,
            style: Theme.of(context).textTheme.titleLarge,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(color: muted),
          ),
          if (action != null) ...[const SizedBox(height: 18), action!],
        ],
      ),
    ),
  );
}

class Surface extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;
  const Surface({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
  });
  @override
  Widget build(BuildContext context) => Material(
    color: Colors.white,
    clipBehavior: Clip.antiAlias,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(18),
      side: const BorderSide(color: Color(0xFFE4EBE5)),
    ),
    child: Padding(padding: padding, child: child),
  );
}

class ProductImage extends StatelessWidget {
  final String? path;
  final double? height;
  final BoxFit fit;
  const ProductImage(
    this.path, {
    super.key,
    this.height,
    this.fit = BoxFit.cover,
  });
  @override
  Widget build(BuildContext context) => Image.asset(
    path ?? 'assets/images/placeholder.png',
    height: height,
    width: double.infinity,
    fit: fit,
    errorBuilder: (_, error, stack) => Image.asset(
      'assets/images/placeholder.png',
      height: height,
      width: double.infinity,
      fit: fit,
    ),
  );
}

Widget sectionTitle(BuildContext context, String title, {Widget? trailing}) =>
    Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: Theme.of(context).textTheme.titleLarge
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
          ),
          ?trailing,
        ],
      ),
    );
Widget amountRow(String label, int value, {bool bold = false}) => Padding(
  padding: const EdgeInsets.symmetric(vertical: 5),
  child: Row(
    children: [
      Expanded(child: Text(label)),
      Text(
        rupiah(value),
        style: TextStyle(
          fontWeight: bold ? FontWeight.w800 : FontWeight.w500,
          color: bold ? accent : ink,
        ),
      ),
    ],
  ),
);

class Quantity extends StatelessWidget {
  final String id;
  final int value;
  final void Function(int)? onChanged;
  const Quantity({
    super.key,
    required this.id,
    required this.value,
    this.onChanged,
  });
  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      iconAction(
        '${id}_decrease',
        'Kurangi jumlah',
        Icons.remove,
        onChanged == null || value <= 1 ? null : () => onChanged!(value - 1),
      ),
      target(
        id,
        Text('$value', style: const TextStyle(fontWeight: FontWeight.w700)),
      ),
      iconAction(
        '${id}_increase',
        'Tambah jumlah',
        Icons.add,
        onChanged == null ? null : () => onChanged!(value + 1),
      ),
    ],
  );
}

class SessionNotice extends ConsumerWidget {
  const SessionNotice({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) => const Padding(
    padding: EdgeInsets.symmetric(vertical: 12),
    child: Text(
      'SANDBOX DEMO • Akun & pembayaran simulasi.\nGunakan data fiktif untuk latihan.',
      style: TextStyle(fontSize: 12, color: muted),
    ),
  );
}

ShopController controller(WidgetRef ref) => ref.read(shopProvider.notifier);
IconData categoryIcon(String icon) => switch (icon) {
  'bag' => Icons.work_outline,
  'headphones' => Icons.headphones_outlined,
  'shirt' => Icons.checkroom_outlined,
  _ => Icons.chair_outlined,
};
