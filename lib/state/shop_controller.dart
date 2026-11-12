import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/local_repository.dart';
import '../data/mock_service.dart';
import '../domain/models.dart';
import '../domain/rules.dart';

final repositoryProvider = Provider<LocalRepository>(
  (ref) => throw UnimplementedError(),
);
final shopProvider = NotifierProvider<ShopController, ShopState>(
  ShopController.new,
);

class ShopController extends Notifier<ShopState> {
  LocalRepository get repo => ref.read(repositoryProvider);
  MockService get service => MockService(repo);
  @override
  ShopState build() => repo.current;
  Future<T> run<T>(String operation, T Function(ShopState) action) async {
    try {
      await service.tick();
      await service.before(operation);
      // A fixed mock delay may cross the payment deadline.
      await service.tick();
      return await repo.transact(action);
    } finally {
      state = repo.current;
    }
  }

  Future<void> refresh() => run('catalog', (_) {});
  Future<void> tick() async {
    await service.tick();
    state = repo.current;
  }

  LocalUser requireUser(ShopState s) {
    if (s.user == null) throw ShopException('Masuk terlebih dahulu.');
    return s.user!;
  }

  void importGuest(ShopState s) {
    final u = requireUser(s);
    for (final l in s.guestCart) {
      final existing = u.cart.where((c) => c.id == l.id).firstOrNull;
      Rules.line(
        s.product(l.productId),
        l.variantId,
        (existing?.quantity ?? 0) + l.quantity,
      );
      if (existing == null) {
        u.cart.add(
          CartLine(l.productId, l.variantId, l.quantity, selected: l.selected),
        );
      } else {
        existing.quantity += l.quantity;
        existing.selected = l.selected;
      }
    }
    s.guestCart.clear();
  }

  Future<void> login(
    String email,
    String password, {
    bool transferGuest = false,
  }) => run('login', (s) {
    if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email.trim()) ||
        password.isEmpty) {
      throw ShopException('Isi email yang valid dan password.');
    }
    final u = s.users
        .where((u) => u.email == email.trim().toLowerCase())
        .firstOrNull;
    if (u == null || u.passwordHash != passwordDigest(password, u.salt)) {
      throw ShopException('Email atau password salah.');
    }
    s.sessionId = u.id;
    if (transferGuest) importGuest(s);
  });
  Future<void> register(
    String name,
    String email,
    String password,
    String confirmation, {
    bool transferGuest = false,
  }) => run('register', (s) {
    email = email.trim().toLowerCase();
    if (name.trim().isEmpty) throw ShopException('Nama wajib diisi.');
    if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email)) {
      throw ShopException('Format email tidak valid.');
    }
    if (password.length < 8 ||
        !RegExp('[0-9]').hasMatch(password) ||
        !RegExp('[a-zA-Z]').hasMatch(password)) {
      throw ShopException(
        'Password minimal 8 karakter dengan huruf dan angka.',
      );
    }
    if (password != confirmation) {
      throw ShopException('Konfirmasi password tidak cocok.');
    }
    if (s.users.any((u) => u.email == email)) {
      throw ShopException('Email sudah terdaftar secara lokal.');
    }
    final id = s.nextId('user');
    final salt = List.generate(
      16,
      (_) => Random.secure().nextInt(256).toRadixString(16).padLeft(2, '0'),
    ).join();
    s.users.add(
      LocalUser.fromJson({
        'id': id,
        'email': email,
        'name': name.trim(),
        'salt': salt,
        'passwordHash': passwordDigest(password, salt),
      }),
    );
    s.sessionId = id;
    if (transferGuest) importGuest(s);
  });
  Future<void> logout() => run('logout', (s) {
    s.sessionId = null;
  });
  Future<void> profile(String name) => run('profile', (s) {
    if (name.trim().isEmpty) throw ShopException('Nama wajib diisi.');
    requireUser(s).name = name.trim();
  });
  Future<void> addCart(String productId, String? variantId, int quantity) =>
      run('cart', (s) {
        final p = s.product(productId);
        final existing = s.cart
            .where((l) => l.productId == productId && l.variantId == variantId)
            .firstOrNull;
        Rules.line(p, variantId, (existing?.quantity ?? 0) + quantity);
        if (quantity < 1) throw ShopException('Jumlah minimal 1.');
        if (existing == null) {
          s.cart.add(CartLine(productId, variantId, quantity));
        } else {
          existing.quantity += quantity;
          existing.selected = true;
        }
      });
  Future<void> cartQuantity(String id, int quantity) => run('cart', (s) {
    final line = s.cart.firstWhere((l) => l.id == id);
    Rules.line(s.product(line.productId), line.variantId, quantity);
    line.quantity = quantity;
  });
  Future<void> cartSelect(String id, bool selected) => run('cart', (s) {
    s.cart.firstWhere((l) => l.id == id).selected = selected;
  });
  Future<void> cartSelectAll(bool selected) => run('cart', (s) {
    for (final l in s.cart) {
      l.selected = selected;
    }
  });
  Future<void> removeCart(String id) => run('cart', (s) {
    s.cart.removeWhere((l) => l.id == id);
  });
  Future<void> buyNow(String productId, String? variantId, int quantity) =>
      run('cart', (s) {
        Rules.line(s.product(productId), variantId, quantity);
        for (final l in s.cart) {
          l.selected = false;
        }
        final existing = s.cart
            .where((l) => l.productId == productId && l.variantId == variantId)
            .firstOrNull;
        if (existing == null) {
          s.cart.add(CartLine(productId, variantId, quantity));
        } else {
          existing.quantity = quantity;
          existing.selected = true;
        }
      });
  Future<void> wishlist(String id) => run('wishlist', (s) {
    final u = requireUser(s);
    if (u.wishlist.contains(id)) {
      u.wishlist.remove(id);
    } else {
      u.wishlist.add(id);
    }
  });
  Future<void> saveAddress(Address a) => run('address', (s) {
    Rules.address(a);
    final u = requireUser(s);
    final index = u.addresses.indexWhere((x) => x.id == a.id);
    final address = Address(
      id: a.id.isEmpty ? s.nextId('address') : a.id,
      recipient: a.recipient.trim(),
      phone: a.phone,
      city: a.city,
      postalCode: a.postalCode,
      detail: a.detail.trim(),
    );
    if (index < 0) {
      u.addresses.add(address);
    } else {
      u.addresses[index] = address;
    }
    u.primaryAddress ??= address.id;
  });
  Future<void> deleteAddress(String id) => run('address', (s) {
    final u = requireUser(s);
    u.addresses.removeWhere((a) => a.id == id);
    if (u.primaryAddress == id) u.primaryAddress = u.addresses.firstOrNull?.id;
  });
  Future<void> primaryAddress(String id) => run('address', (s) {
    final u = requireUser(s);
    if (!u.addresses.any((a) => a.id == id)) {
      throw ShopException('Alamat tidak ditemukan.');
    }
    u.primaryAddress = id;
  });
  Future<List<String>> checkout({
    required String requestId,
    required String addressId,
    required String shipping,
    required String voucher,
    required PaymentMethod method,
    required Map<String, String> notes,
    int? expectedTotal,
  }) => run('checkout', (s) {
    final u = requireUser(s);
    final key = '${u.id}:$requestId';
    if (s.checkoutRequests.containsKey(key)) return s.checkoutRequests[key]!;
    final address = u.addresses.where((a) => a.id == addressId).firstOrNull;
    if (address == null) {
      throw ShopException('Tambahkan dan pilih alamat pengiriman.');
    }
    final q = Quote.calculate(s, address, shipping, voucher);
    if (expectedTotal != null && q.total != expectedTotal) {
      throw ShopException(
        'Harga telah berubah. Periksa ringkasan terbaru lalu coba lagi.',
      );
    }
    final stores = q.subtotals.keys.toList();
    final discounts = Rules.allocate(
      q.discount,
      stores
          .map(
            (id) => q.voucher?.type == 'shipping'
                ? q.shipping[id]!
                : q.subtotals[id]!,
          )
          .toList(),
    );
    final checkoutId = s.nextId('checkout');
    final ids = <String>[];
    for (var i = 0; i < stores.length; i++) {
      final storeId = stores[i], lines = <OrderLine>[];
      for (final l in q.lines.where(
        (l) => s.product(l.productId).storeId == storeId,
      )) {
        final p = s.product(l.productId);
        lines.add(
          OrderLine.fromJson({
            'productId': p.id,
            'name': p.name,
            'variantId': l.variantId,
            'variantLabel': p.variant(l.variantId)?.label ?? 'Standar',
            'image': p.images.firstOrNull ?? 'assets/images/placeholder.png',
            'price': p.priceFor(l.variantId),
            'quantity': l.quantity,
          }),
        );
        p.changeStock(l.variantId, -l.quantity);
      }
      final id = s.nextId('order');
      ids.add(id);
      s.orders.insert(
        0,
        Order.fromJson({
          'id': id,
          'checkoutId': checkoutId,
          'userId': u.id,
          'storeId': storeId,
          'storeName': s.store(storeId).name,
          'note': notes[storeId] ?? '',
          'shipping': shipping,
          'voucherCode': q.voucher?.code ?? '',
          'address': address.toJson(),
          'lines': lines.map((l) => l.toJson()).toList(),
          'subtotal': q.subtotals[storeId],
          'shippingCost': q.shipping[storeId],
          'discount': discounts[i],
          'created': s.lab.now.toIso8601String(),
          'expires': s.lab.now
              .add(const Duration(minutes: 30))
              .toIso8601String(),
          'method': method.name,
          'status': method == PaymentMethod.cod ? 'processing' : 'unpaid',
          'payment': 'unpaid',
          'reserved': true,
        }),
      );
    }
    u.cart.removeWhere((l) => l.selected);
    s.checkoutRequests[key] = ids;
    return ids;
  });
  Future<void> pay(String id) => run('payment', (s) {
    final u = requireUser(s),
        o = s.orders.firstWhere((o) => o.id == id && o.userId == u.id);
    if (o.status != Fulfillment.unpaid || o.method == PaymentMethod.cod) {
      throw ShopException('Pesanan ini tidak dapat dibayar ulang.');
    }
    final result = s.lab.nextPayment;
    s.lab.nextPayment = PaymentResult.success;
    switch (result) {
      case PaymentResult.success:
        o.payment = PaymentState.paid;
        o.status = Fulfillment.processing;
      case PaymentResult.failed:
        o.payment = PaymentState.failed;
      case PaymentResult.pending:
        o.payment = PaymentState.pending;
      case PaymentResult.expired:
        service.release(s, o);
        o.payment = PaymentState.expired;
        o.status = Fulfillment.cancelled;
    }
  });
  Future<void> transition(String id, Fulfillment target) => run('order', (s) {
    final u = requireUser(s),
        o = s.orders.firstWhere((o) => o.id == id && o.userId == u.id);
    Rules.transition(o, target);
    if (target == Fulfillment.cancelled) {
      service.release(s, o);
      o.payment = o.payment == PaymentState.paid
          ? PaymentState.refunded
          : PaymentState.cancelled;
    }
    if (target == Fulfillment.completed) {
      o.reserved = false;
      if (o.method == PaymentMethod.cod) o.payment = PaymentState.paid;
    }
    o.status = target;
  });
  Future<void> reorder(String id) => run('cart', (s) {
    final u = requireUser(s),
        o = s.orders.firstWhere((o) => o.id == id && o.userId == u.id);
    for (final l in o.lines) {
      final p = s.product(l.productId);
      final existing = u.cart
          .where(
            (c) => c.productId == l.productId && c.variantId == l.variantId,
          )
          .firstOrNull;
      Rules.line(p, l.variantId, (existing?.quantity ?? 0) + l.quantity);
      if (existing == null) {
        u.cart.add(CartLine(l.productId, l.variantId, l.quantity));
      } else {
        existing.quantity += l.quantity;
        existing.selected = true;
      }
    }
  });
  Future<void> review(
    String orderId,
    String lineId,
    int rating,
    String comment,
  ) => run('review', (s) {
    final u = requireUser(s),
        o = s.orders.firstWhere((o) => o.id == orderId && o.userId == u.id);
    if (o.status != Fulfillment.completed) {
      throw ShopException('Ulasan hanya untuk pesanan selesai.');
    }
    final line = o.lines.firstWhere((l) => l.id == lineId);
    if (s.reviews.any((r) => r.orderId == orderId && r.lineId == lineId)) {
      throw ShopException('Item ini sudah diulas.');
    }
    if (rating < 1 || rating > 5 || comment.trim().isEmpty) {
      throw ShopException('Isi rating 1–5 dan komentar.');
    }
    s.reviews.add(
      Review.fromJson({
        'orderId': orderId,
        'lineId': lineId,
        'userId': u.id,
        'productId': line.productId,
        'rating': rating,
        'comment': comment.trim(),
      }),
    );
  });
  Future<void> lab(void Function(ShopState) action) async {
    await repo.transact((s) {
      action(s);
      service.expire(s);
    });
    state = repo.current;
  }

  Future<void> reset() async {
    await repo.reset();
    state = repo.current;
  }
}
