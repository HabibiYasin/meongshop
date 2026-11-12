import 'dart:math';

import 'models.dart';

class ShopException implements Exception {
  final String message;
  ShopException(this.message);
  @override
  String toString() => message;
}

const cities = ['Jakarta', 'Bandung', 'Surabaya', 'Yogyakarta', 'Medan'];

class Rules {
  static int shipping(String origin, String destination, String service) =>
      (origin == destination ? 10000 : 18000) +
      (service == 'express' ? 12000 : 0);
  static int discount(Voucher v, int subtotal, int shipping, DateTime now) {
    if (now.isBefore(v.starts) || now.isAfter(v.ends)) {
      throw ShopException('Voucher belum berlaku atau sudah kedaluwarsa.');
    }
    if (subtotal < v.minimum) {
      throw ShopException('Minimum belanja voucher Rp${v.minimum}.');
    }
    int amount = switch (v.type) {
      'fixed' => v.value,
      'percent' => subtotal * v.value ~/ 100,
      'shipping' => shipping,
      _ => throw ShopException('Tipe voucher tidak dikenal.'),
    };
    if (v.maximum != null) amount = min(amount, v.maximum!);
    return max(0, min(amount, v.type == 'shipping' ? shipping : subtotal));
  }

  static void line(Product p, String? variantId, int quantity) {
    if (p.variants.isNotEmpty && p.variant(variantId) == null) {
      throw ShopException('Pilih varian produk terlebih dahulu.');
    }
    if (p.variants.isEmpty && variantId != null) {
      throw ShopException('Varian tidak tersedia.');
    }
    if (quantity < 1) {
      throw ShopException('Jumlah minimal 1.');
    }
    if (p.stockFor(variantId) < quantity) {
      throw ShopException(
        'Stok ${p.name} tidak cukup. Tersedia ${p.stockFor(variantId)}.',
      );
    }
  }

  static void address(Address a) {
    if (a.recipient.trim().isEmpty || a.detail.trim().length < 5) {
      throw ShopException(
        'Nama dan alamat lengkap wajib diisi (alamat minimal 5 karakter).',
      );
    }
    if (!RegExp(r'^0[0-9]{9,13}$').hasMatch(a.phone)) {
      throw ShopException('Nomor telepon harus 10–14 digit, diawali 0.');
    }
    if (!RegExp(r'^[0-9]{5}$').hasMatch(a.postalCode)) {
      throw ShopException('Kode pos harus 5 digit.');
    }
    if (!cities.contains(a.city)) {
      throw ShopException('Pilih kota yang tersedia.');
    }
  }

  static void transition(Order o, Fulfillment target) {
    final valid = switch (o.status) {
      Fulfillment.unpaid => target == Fulfillment.cancelled,
      Fulfillment.processing =>
        target == Fulfillment.shipped || target == Fulfillment.cancelled,
      Fulfillment.shipped => target == Fulfillment.completed,
      _ => false,
    };
    if (!valid) {
      throw ShopException(
        'Transisi ${fulfillmentLabel(o.status)} → ${fulfillmentLabel(target)} tidak diizinkan.',
      );
    }
  }

  static List<int> allocate(int amount, List<int> weights) {
    final sum = weights.fold(0, (a, b) => a + b);
    if (sum == 0) return List.filled(weights.length, 0);
    final result = weights.map((w) => amount * w ~/ sum).toList();
    var remainder = amount - result.fold(0, (a, b) => a + b);
    for (var i = 0; remainder > 0; i = (i + 1) % weights.length) {
      if (result[i] < weights[i]) {
        result[i]++;
        remainder--;
      }
    }
    return result;
  }
}

class Quote {
  final Map<String, int> subtotals, shipping;
  final List<CartLine> lines;
  final int discount;
  final Voucher? voucher;
  Quote(this.subtotals, this.shipping, this.lines, this.discount, this.voucher);
  int get subtotal => subtotals.values.fold(0, (a, b) => a + b);
  int get delivery => shipping.values.fold(0, (a, b) => a + b);
  int get total => subtotal + delivery - discount;
  static Quote calculate(
    ShopState s,
    Address address,
    String service,
    String code,
  ) {
    Rules.address(address);
    if (!['regular', 'express'].contains(service)) {
      throw ShopException('Layanan pengiriman tidak valid.');
    }
    final lines = s.cart.where((l) => l.selected).toList();
    if (lines.isEmpty) {
      throw ShopException('Pilih barang yang akan dibeli.');
    }
    final subtotals = <String, int>{}, shipping = <String, int>{};
    for (final l in lines) {
      final p = s.product(l.productId);
      Rules.line(p, l.variantId, l.quantity);
      subtotals.update(
        p.storeId,
        (v) => v + p.priceFor(l.variantId) * l.quantity,
        ifAbsent: () => p.priceFor(l.variantId) * l.quantity,
      );
      shipping[p.storeId] = Rules.shipping(
        s.store(p.storeId).city,
        address.city,
        service,
      );
    }
    Voucher? voucher;
    if (code.trim().isNotEmpty) {
      voucher = s.vouchers
          .where((v) => v.code == code.trim().toUpperCase())
          .firstOrNull;
      if (voucher == null) {
        throw ShopException('Kode voucher tidak ditemukan.');
      }
    }
    final discount = voucher == null
        ? 0
        : Rules.discount(
            voucher,
            subtotals.values.fold(0, (a, b) => a + b),
            shipping.values.fold(0, (a, b) => a + b),
            s.lab.now,
          );
    return Quote(subtotals, shipping, lines, discount, voucher);
  }
}
