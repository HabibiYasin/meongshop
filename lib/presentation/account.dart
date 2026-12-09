import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/local_repository.dart';
import '../domain/models.dart';
import '../domain/rules.dart';
import '../state/shop_controller.dart';
import 'common.dart';
import 'catalog.dart';
import 'orders.dart';

Future<bool> ensureLogin(BuildContext context, WidgetRef ref) async {
  if (ref.read(shopProvider).user != null) return true;
  await open(context, const LoginPage());
  return context.mounted && ref.read(shopProvider).user != null;
}

class AccountPage extends ConsumerWidget {
  const AccountPage({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(shopProvider).user;
    return PageFrame(
      title: 'Ruang akun',
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Surface(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const CircleAvatar(
                  radius: 30,
                  backgroundColor: Color(0xFFE1EEE7),
                  child: Icon(Icons.person_outline, color: accent, size: 34),
                ),
                const SizedBox(height: 16),
                Text(
                  user?.name ?? 'Halo, selamat datang.',
                  style: Theme.of(context).textTheme.headlineSmall
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 6),
                Text(
                  user?.email ?? 'Masuk untuk menyimpan perjalanan belanjamu.',
                  style: const TextStyle(color: muted),
                ),
                if (user != null) ...[
                  const SizedBox(height: 10),
                  target(
                    'account_balance_amount',
                    Text(
                      'Saldo ${rupiah(user.balance)}',
                      style: const TextStyle(
                        color: accent,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
                const SessionNotice(),
                if (user == null)
                  ActionButton(
                    id: 'account_login_button',
                    label: 'Masuk',
                    action: () async {
                      await open(context, const LoginPage());
                    },
                  )
                else
                  ActionButton(
                    id: 'account_edit_profile_button',
                    label: 'Edit profil',
                    outlined: true,
                    action: () async {
                      await open(context, const ProfilePage());
                    },
                  ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          if (user != null) ...[
            menu(
              context,
              'account_orders_button',
              'Pesanan saya',
              'Lacak dan kelola pesanan simulasi',
              Icons.receipt_long_outlined,
              const OrdersPage(),
            ),
            menu(
              context,
              'account_addresses_button',
              'Alamat pengiriman',
              'Alamat fiktif untuk latihan',
              Icons.location_on_outlined,
              const AddressesPage(),
            ),
            menu(
              context,
              'account_wishlist_button',
              'Wishlist',
              'Barang yang kamu simpan',
              Icons.favorite_border,
              const WishlistPage(),
            ),
          ],
          menu(
            context,
            'account_vouchers_button',
            'Voucher demo',
            'Lihat kode dan ketentuan',
            Icons.confirmation_number_outlined,
            const VoucherPage(),
          ),
          if (user != null) ...[
            const SizedBox(height: 20),
            ActionButton(
              id: 'account_logout_button',
              label: 'Keluar dari akun',
              outlined: true,
              action: () => controller(ref).logout(),
            ),
          ],
          Padding(
            padding: const EdgeInsets.only(top: 24),
            child: Wrap(
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              runSpacing: 6,
              children: [
                Image.asset(
                  'assets/images/Logo Black.png',
                  width: 28,
                  height: 28,
                  excludeFromSemantics: true,
                  cacheWidth: 96,
                ),
                const Text(
                  'Credit to Habibi Yasin',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: muted, fontSize: 12),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget menu(
    BuildContext context,
    String id,
    String title,
    String subtitle,
    IconData icon,
    Widget page,
  ) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: target(
      id,
      Surface(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        child: ListTile(
          leading: Icon(icon, color: accent),
          title: Text(title),
          subtitle: Text(subtitle, style: const TextStyle(fontSize: 12)),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => open(context, page),
        ),
      ),
    ),
  );
}

class LoginPage extends ConsumerStatefulWidget {
  const LoginPage({super.key});
  @override
  ConsumerState<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends ConsumerState<LoginPage> {
  final email = TextEditingController(), password = TextEditingController();
  bool transfer = true, submitting = false;
  String? error;
  @override
  void dispose() {
    email.dispose();
    password.dispose();
    super.dispose();
  }

  void fillDemoAccount(String selectedEmail) {
    FocusScope.of(context).unfocus();
    email.text = selectedEmail;
    password.text = demoAccountPassword;
    setState(() => error = null);
  }

  @override
  Widget build(BuildContext context) {
    final guest = ref.watch(shopProvider).guestCart;
    return PageFrame(
      title: 'Masuk',
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              const SizedBox(height: 20),
              const Icon(Icons.shopping_bag_rounded, size: 52, color: accent),
              const SizedBox(height: 22),
              Input(
                id: 'login_email_input',
                label: 'Email',
                controller: email,
                type: TextInputType.emailAddress,
              ),
              Input(
                id: 'login_password_input',
                label: 'Password',
                controller: password,
                secret: true,
              ),
              if (guest.isNotEmpty)
                target(
                  'login_import_guest_checkbox',
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    value: transfer,
                    onChanged: (v) => setState(() => transfer = v!),
                    title: const Text('Pindahkan keranjang tamu ke akun ini'),
                    subtitle: const Text('Stok akan diperiksa kembali.'),
                  ),
                ),
              if (error != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: target(
                    'login_error',
                    Text(error!, style: const TextStyle(color: Colors.red)),
                  ),
                ),
              ActionButton(
                id: 'login_submit_button',
                label: 'Masuk',
                action: () async {
                  setState(() {
                    error = null;
                    submitting = true;
                  });
                  try {
                    await controller(
                      ref,
                    ).login(email.text, password.text, transferGuest: transfer);
                    if (context.mounted) Navigator.pop(context, true);
                  } catch (e) {
                    if (mounted) setState(() => error = e.toString());
                  } finally {
                    if (mounted) setState(() => submitting = false);
                  }
                },
              ),
              const SizedBox(height: 20),
              Surface(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      'Akun uji',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 8),
                    for (final account in demoAccounts)
                      target(
                        'login_${account.id}_button',
                        TextButton(
                          onPressed: submitting
                              ? null
                              : () => fillDemoAccount(account.email),
                          style: TextButton.styleFrom(
                            alignment: Alignment.centerLeft,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 4,
                              vertical: 8,
                            ),
                          ),
                          child: Text('${account.label} • ${account.email}'),
                        ),
                      ),
                    const SizedBox(height: 8),
                    const SelectableText(
                      'Password semua akun $demoAccountPassword',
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

class ProfilePage extends ConsumerStatefulWidget {
  const ProfilePage({super.key});
  @override
  ConsumerState<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends ConsumerState<ProfilePage> {
  late final name = TextEditingController(
    text: ref.read(shopProvider).user?.name ?? '',
  );
  @override
  void dispose() {
    name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PageFrame(
    title: 'Edit profil',
    child: ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Input(
          id: 'profile_name_input',
          label: 'Nama tampilan',
          controller: name,
        ),
        ActionButton(
          id: 'profile_save_button',
          label: 'Simpan profil',
          action: () async {
            await controller(ref).profile(name.text);
            if (context.mounted) {
              toast(context, 'Profil diperbarui.');
              Navigator.pop(context);
            }
          },
        ),
        const SessionNotice(),
      ],
    ),
  );
}

class AddressesPage extends ConsumerWidget {
  final bool select;
  const AddressesPage({super.key, this.select = false});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(shopProvider).user;
    return PageFrame(
      title: select ? 'Pilih alamat' : 'Alamat pengiriman',
      actions: [
        iconAction(
          'address_add_button',
          'Tambah alamat',
          Icons.add,
          () => open(context, const AddressEditor()),
        ),
      ],
      child: user == null
          ? const EmptyState(
              'Masuk terlebih dahulu',
              'Alamat disimpan untuk setiap akun.',
            )
          : user.addresses.isEmpty
          ? EmptyState(
              'Alamat pertama kamu',
              'Tambahkan alamat fiktif untuk checkout.',
              icon: Icons.location_on_outlined,
              action: ActionButton(
                id: 'address_empty_add_button',
                label: 'Tambah alamat',
                action: () async {
                  await open(context, const AddressEditor());
                },
              ),
            )
          : ListView(
              padding: const EdgeInsets.all(20),
              children: user.addresses
                  .map(
                    (a) => Padding(
                      padding: const EdgeInsets.only(bottom: 14),
                      child: Surface(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (user.primaryAddress == a.id)
                              const Padding(
                                padding: EdgeInsets.only(bottom: 8),
                                child: Text(
                                  'ALAMAT UTAMA',
                                  style: TextStyle(
                                    fontSize: 10,
                                    color: accent,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 1,
                                  ),
                                ),
                              ),
                            Text(a.label, style: const TextStyle(height: 1.6)),
                            const SizedBox(height: 12),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                if (select)
                                  ActionButton(
                                    id: 'address_${a.id}_select_button',
                                    label: 'Kirim ke sini',
                                    action: () async {
                                      Navigator.pop(context, a.id);
                                    },
                                  ),
                                ActionButton(
                                  id: 'address_${a.id}_edit_button',
                                  label: 'Edit',
                                  outlined: true,
                                  action: () async {
                                    await open(
                                      context,
                                      AddressEditor(address: a),
                                    );
                                  },
                                ),
                                if (user.primaryAddress != a.id)
                                  ActionButton(
                                    id: 'address_${a.id}_primary_button',
                                    label: 'Jadikan utama',
                                    outlined: true,
                                    action: () =>
                                        controller(ref).primaryAddress(a.id),
                                  ),
                                ActionButton(
                                  id: 'address_${a.id}_delete_button',
                                  label: 'Hapus',
                                  outlined: true,
                                  action: () async {
                                    final yes = await confirmAction(
                                      context,
                                      'Hapus alamat?',
                                      'Alamat yang sudah tersimpan di pesanan tetap tersedia dalam riwayat.',
                                      'address_delete_confirm_button',
                                    );
                                    if (yes) {
                                      await controller(ref).deleteAddress(a.id);
                                    }
                                  },
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  )
                  .toList(),
            ),
    );
  }
}

Future<bool> confirmAction(
  BuildContext context,
  String title,
  String message,
  String id,
) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          target(
            id,
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Ya, lanjutkan'),
            ),
          ),
        ],
      ),
    ) ??
    false;

class AddressEditor extends ConsumerStatefulWidget {
  final Address? address;
  const AddressEditor({super.key, this.address});
  @override
  ConsumerState<AddressEditor> createState() => _AddressEditorState();
}

class _AddressEditorState extends ConsumerState<AddressEditor> {
  late final recipient = TextEditingController(
        text: widget.address?.recipient ?? '',
      ),
      phone = TextEditingController(text: widget.address?.phone ?? ''),
      postal = TextEditingController(text: widget.address?.postalCode ?? ''),
      detail = TextEditingController(text: widget.address?.detail ?? '');
  late String city = widget.address?.city ?? cities.first;
  @override
  void dispose() {
    for (final c in [recipient, phone, postal, detail]) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PageFrame(
    title: widget.address == null ? 'Tambah alamat' : 'Edit alamat',
    child: ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Input(
          id: 'address_recipient_input',
          label: 'Nama penerima',
          controller: recipient,
        ),
        Input(
          id: 'address_phone_input',
          label: 'Nomor telepon fiktif',
          controller: phone,
          type: TextInputType.phone,
        ),
        target(
          'address_city_input',
          DropdownButtonFormField<String>(
            isExpanded: true,
            initialValue: city,
            decoration: const InputDecoration(labelText: 'Kota'),
            items: cities
                .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                .toList(),
            onChanged: (v) => city = v!,
          ),
        ),
        const SizedBox(height: 14),
        Input(
          id: 'address_postal_input',
          label: 'Kode pos',
          controller: postal,
          type: TextInputType.number,
        ),
        Input(
          id: 'address_detail_input',
          label: 'Alamat lengkap (minimal 5 karakter)',
          controller: detail,
          lines: 3,
        ),
        ActionButton(
          id: 'address_save_button',
          label: 'Simpan alamat',
          action: () async {
            await controller(ref).saveAddress(
              Address(
                id: widget.address?.id ?? '',
                recipient: recipient.text,
                phone: phone.text.trim(),
                city: city,
                postalCode: postal.text.trim(),
                detail: detail.text,
              ),
            );
            if (context.mounted) Navigator.pop(context);
          },
        ),
        const SessionNotice(),
      ],
    ),
  );
}
