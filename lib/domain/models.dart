import 'dart:convert';

typedef Json = Map<String, dynamic>;
List<Json> objects(dynamic value) => (value as List? ?? [])
    .map((e) => Map<String, dynamic>.from(e as Map))
    .toList();

class Store {
  final String id, name, description, logo, city;
  Store.fromJson(Json j)
    : id = j['id'],
      name = j['name'],
      description = j['description'],
      logo = j['logo'],
      city = j['city'];
  Json toJson() => {
    'id': id,
    'name': name,
    'description': description,
    'logo': logo,
    'city': city,
  };
}

class Category {
  final String id, name, icon;
  Category.fromJson(Json j) : id = j['id'], name = j['name'], icon = j['icon'];
  Json toJson() => {'id': id, 'name': name, 'icon': icon};
}

class Variant {
  final String id;
  final Map<String, String> attributes;
  int price, stock;
  Variant.fromJson(Json j)
    : id = j['id'],
      attributes = Map<String, String>.from(j['attributes']),
      price = j['price'],
      stock = j['stock'];
  String get label => attributes.values.join(' / ');
  Json toJson() => {
    'id': id,
    'attributes': attributes,
    'price': price,
    'stock': stock,
  };
}

class Product {
  final String id, storeId, name, description, categoryId;
  final List<String> images;
  int price;
  int baseStock;
  final List<Variant> variants;
  Product.fromJson(Json j)
    : id = j['id'],
      storeId = j['storeId'],
      name = j['name'],
      description = j['description'],
      categoryId = j['categoryId'],
      images = List<String>.from(j['images']),
      price = j['price'],
      baseStock = j['stock'],
      variants = objects(j['variants']).map(Variant.fromJson).toList();
  int get stock =>
      variants.isEmpty ? baseStock : variants.fold(0, (s, v) => s + v.stock);
  Variant? variant(String? id) => variants.where((v) => v.id == id).firstOrNull;
  int priceFor(String? id) => variants.isEmpty ? price : variant(id)!.price;
  int stockFor(String? id) => variants.isEmpty ? baseStock : variant(id)!.stock;
  void changeStock(String? id, int delta) {
    if (variants.isEmpty) {
      baseStock += delta;
    } else {
      variant(id)!.stock += delta;
    }
  }

  Json toJson() => {
    'id': id,
    'storeId': storeId,
    'name': name,
    'description': description,
    'categoryId': categoryId,
    'images': images,
    'price': price,
    'stock': baseStock,
    'variants': variants.map((v) => v.toJson()).toList(),
  };
}

class Voucher {
  final String id, code, type;
  final int value, minimum;
  final int? maximum;
  final bool vipOnly;
  final DateTime starts, ends;
  Voucher.fromJson(Json j)
    : id = j['id'],
      code = j['code'],
      type = j['type'],
      value = j['value'],
      minimum = j['minimum'],
      maximum = j['maximum'],
      vipOnly = j['vipOnly'] ?? false,
      starts = DateTime.parse(j['starts']),
      ends = DateTime.parse(j['ends']);
  Json toJson() => {
    'id': id,
    'code': code,
    'type': type,
    'value': value,
    'minimum': minimum,
    'maximum': maximum,
    'vipOnly': vipOnly,
    'starts': starts.toIso8601String(),
    'ends': ends.toIso8601String(),
  };
}

class CartLine {
  final String productId;
  final String? variantId;
  int quantity;
  bool selected;
  CartLine(
    this.productId,
    this.variantId,
    this.quantity, {
    this.selected = true,
  });
  String get id => '${productId}_${variantId ?? 'base'}';
  CartLine.fromJson(Json j)
    : productId = j['productId'],
      variantId = j['variantId'],
      quantity = j['quantity'],
      selected = j['selected'];
  Json toJson() => {
    'productId': productId,
    'variantId': variantId,
    'quantity': quantity,
    'selected': selected,
  };
}

class Address {
  final String id, recipient, phone, city, postalCode, detail;
  const Address({
    required this.id,
    required this.recipient,
    required this.phone,
    required this.city,
    required this.postalCode,
    required this.detail,
  });
  Address.fromJson(Json j)
    : id = j['id'],
      recipient = j['recipient'],
      phone = j['phone'],
      city = j['city'],
      postalCode = j['postalCode'],
      detail = j['detail'];
  String get label => '$recipient • $phone\n$detail, $city $postalCode';
  Json toJson() => {
    'id': id,
    'recipient': recipient,
    'phone': phone,
    'city': city,
    'postalCode': postalCode,
    'detail': detail,
  };
}

class LocalUser {
  final String id, email, passwordHash, salt;
  final bool isBlocked, isVip;
  int balance;
  String name;
  final List<CartLine> cart;
  final List<Address> addresses;
  final List<String> wishlist;
  String? primaryAddress;
  LocalUser.fromJson(Json j)
    : id = j['id'],
      email = j['email'],
      passwordHash = j['passwordHash'],
      salt = j['salt'],
      isBlocked = j['isBlocked'] ?? false,
      isVip = j['isVip'] ?? false,
      balance = j['balance'] ?? 0,
      name = j['name'],
      cart = objects(j['cart']).map(CartLine.fromJson).toList(),
      addresses = objects(j['addresses']).map(Address.fromJson).toList(),
      wishlist = List<String>.from(j['wishlist'] ?? []),
      primaryAddress = j['primaryAddress'];
  Json toJson() => {
    'id': id,
    'email': email,
    'passwordHash': passwordHash,
    'salt': salt,
    'isBlocked': isBlocked,
    'isVip': isVip,
    'balance': balance,
    'name': name,
    'cart': cart.map((e) => e.toJson()).toList(),
    'addresses': addresses.map((e) => e.toJson()).toList(),
    'wishlist': wishlist,
    'primaryAddress': primaryAddress,
  };
}

enum Fulfillment {
  unpaid,
  processing,
  dispatching,
  shipped,
  delivered,
  completed,
  cancelled,
  returnRequested,
  returned,
}

enum OrderGroup {
  unpaid('Belum bayar'),
  packing('Dikemas'),
  shipping('Dikirim'),
  completed('Selesai'),
  cancelled('Dibatalkan'),
  returns('Pengembalian');

  const OrderGroup(this.label);
  final String label;
}

enum PaymentState {
  unpaid,
  pending,
  failed,
  paid,
  expired,
  refunded,
  cancelled,
}

enum PaymentMethod { balance, bank, wallet, cod }

enum ReturnReason {
  damaged('Saya menerima pesanan namun bermasalah'),
  missing('Saya tidak menerima sebagian/semua pesanan');

  const ReturnReason(this.label);
  final String label;
}

enum PaymentResult { success, failed, pending, expired }

String fulfillmentLabel(Fulfillment s) => switch (s) {
  Fulfillment.unpaid => 'Belum bayar',
  Fulfillment.processing => 'Dikemas',
  Fulfillment.dispatching => 'Diproses',
  Fulfillment.shipped => 'Dikirim',
  Fulfillment.delivered => 'Sampai',
  Fulfillment.completed => 'Selesai',
  Fulfillment.cancelled => 'Dibatalkan',
  Fulfillment.returnRequested => 'Pengembalian diajukan',
  Fulfillment.returned => 'Pengembalian disetujui',
};
String paymentLabel(PaymentState s) => switch (s) {
  PaymentState.unpaid => 'Belum dibayar',
  PaymentState.pending => 'Menunggu pembayaran',
  PaymentState.failed => 'Pembayaran gagal',
  PaymentState.paid => 'Lunas (simulasi)',
  PaymentState.expired => 'Kedaluwarsa',
  PaymentState.refunded => 'Dikembalikan (simulasi)',
  PaymentState.cancelled => 'Pembayaran dibatalkan',
};
String methodLabel(PaymentMethod m) => switch (m) {
  PaymentMethod.balance => 'Saldo',
  PaymentMethod.bank => 'Transfer bank',
  PaymentMethod.wallet => 'E-wallet',
  PaymentMethod.cod => 'COD',
};

class OrderLine {
  final String productId, name, variantLabel, image;
  final String? variantId;
  final int price, quantity;
  OrderLine.fromJson(Json j)
    : productId = j['productId'],
      name = j['name'],
      variantLabel = j['variantLabel'],
      image = j['image'],
      variantId = j['variantId'],
      price = j['price'],
      quantity = j['quantity'];
  String get id => '${productId}_${variantId ?? 'base'}';
  Json toJson() => {
    'productId': productId,
    'name': name,
    'variantLabel': variantLabel,
    'image': image,
    'variantId': variantId,
    'price': price,
    'quantity': quantity,
  };
}

class Order {
  final String id,
      checkoutId,
      userId,
      storeId,
      storeName,
      note,
      shipping,
      voucherCode;
  final Address address;
  final List<OrderLine> lines;
  final int subtotal, shippingCost, discount;
  final DateTime created, expires;
  final PaymentMethod method;
  Fulfillment status;
  PaymentState payment;
  ReturnReason? returnReason;
  bool reserved;
  Order.fromJson(Json j)
    : id = j['id'],
      checkoutId = j['checkoutId'],
      userId = j['userId'],
      storeId = j['storeId'],
      storeName = j['storeName'],
      note = j['note'],
      shipping = j['shipping'],
      voucherCode = j['voucherCode'],
      address = Address.fromJson(j['address']),
      lines = objects(j['lines']).map(OrderLine.fromJson).toList(),
      subtotal = j['subtotal'],
      shippingCost = j['shippingCost'],
      discount = j['discount'],
      created = DateTime.parse(j['created']),
      expires = DateTime.parse(j['expires']),
      method = PaymentMethod.values.byName(j['method']),
      status = Fulfillment.values.byName(j['status']),
      payment = PaymentState.values.byName(j['payment']),
      returnReason = j['returnReason'] == null
          ? null
          : ReturnReason.values.byName(j['returnReason']),
      reserved = j['reserved'];
  int get total => subtotal + shippingCost - discount;
  OrderGroup get group => switch (status) {
    Fulfillment.unpaid => OrderGroup.unpaid,
    Fulfillment.processing when payment == PaymentState.paid =>
      OrderGroup.packing,
    Fulfillment.processing ||
    Fulfillment.dispatching ||
    Fulfillment.shipped ||
    Fulfillment.delivered => OrderGroup.shipping,
    Fulfillment.completed => OrderGroup.completed,
    Fulfillment.cancelled => OrderGroup.cancelled,
    Fulfillment.returnRequested || Fulfillment.returned => OrderGroup.returns,
  };
  String get statusLabel =>
      status == Fulfillment.processing && group == OrderGroup.shipping
      ? fulfillmentLabel(Fulfillment.dispatching)
      : fulfillmentLabel(status);
  Json toJson() => {
    'id': id,
    'checkoutId': checkoutId,
    'userId': userId,
    'storeId': storeId,
    'storeName': storeName,
    'note': note,
    'shipping': shipping,
    'voucherCode': voucherCode,
    'address': address.toJson(),
    'lines': lines.map((e) => e.toJson()).toList(),
    'subtotal': subtotal,
    'shippingCost': shippingCost,
    'discount': discount,
    'created': created.toIso8601String(),
    'expires': expires.toIso8601String(),
    'method': method.name,
    'status': status.name,
    'payment': payment.name,
    'returnReason': returnReason?.name,
    'reserved': reserved,
  };
}

class Review {
  final String orderId, lineId, userId, productId, comment;
  final int rating;
  Review.fromJson(Json j)
    : orderId = j['orderId'],
      lineId = j['lineId'],
      userId = j['userId'],
      productId = j['productId'],
      comment = j['comment'],
      rating = j['rating'];
  Json toJson() => {
    'orderId': orderId,
    'lineId': lineId,
    'userId': userId,
    'productId': productId,
    'comment': comment,
    'rating': rating,
  };
}

class LabConfig {
  int delayMs;
  String? errorOperation;
  PaymentResult nextPayment;
  DateTime? simulatedTime;
  bool disableAnimations;
  LabConfig({
    this.delayMs = 0,
    this.errorOperation,
    this.nextPayment = PaymentResult.success,
    this.simulatedTime,
    this.disableAnimations = true,
  });
  LabConfig.fromJson(Json j)
    : delayMs = j['delayMs'] ?? 0,
      errorOperation = j['errorOperation'],
      nextPayment = PaymentResult.values.byName(j['nextPayment'] ?? 'success'),
      simulatedTime = j['simulatedTime'] == null
          ? null
          : DateTime.parse(j['simulatedTime']),
      disableAnimations = j['disableAnimations'] ?? true;
  DateTime get now => simulatedTime ?? DateTime.now().toUtc();
  Json toJson() => {
    'delayMs': delayMs,
    'errorOperation': errorOperation,
    'nextPayment': nextPayment.name,
    'simulatedTime': simulatedTime?.toIso8601String(),
    'disableAnimations': disableAnimations,
  };
}

class ShopState {
  final List<Store> stores;
  final List<Category> categories;
  final List<Product> products;
  final List<Voucher> vouchers;
  final List<LocalUser> users;
  final List<CartLine> guestCart;
  final List<Order> orders;
  final List<Review> reviews;
  final Map<String, List<String>> checkoutRequests;
  LabConfig lab;
  String? sessionId;
  int sequence;
  bool demoAddressesSeeded;
  bool catalogStockUpdated;
  ShopState.fromJson(Json j)
    : stores = objects(j['stores']).map(Store.fromJson).toList(),
      categories = objects(j['categories']).map(Category.fromJson).toList(),
      products = objects(j['products']).map(Product.fromJson).toList(),
      vouchers = objects(j['vouchers']).map(Voucher.fromJson).toList(),
      users = objects(j['users']).map(LocalUser.fromJson).toList(),
      guestCart = objects(j['guestCart']).map(CartLine.fromJson).toList(),
      orders = objects(j['orders']).map(Order.fromJson).toList(),
      reviews = objects(j['reviews']).map(Review.fromJson).toList(),
      checkoutRequests = (j['checkoutRequests'] as Map? ?? {}).map(
        (k, v) => MapEntry(k as String, List<String>.from(v)),
      ),
      lab = LabConfig.fromJson(j['lab'] ?? {}),
      sessionId = j['sessionId'],
      sequence = j['sequence'] ?? 0,
      demoAddressesSeeded = j['demoAddressesSeeded'] ?? false,
      catalogStockUpdated = j['catalogStockUpdated'] ?? false;
  LocalUser? get user =>
      users.where((u) => u.id == sessionId && !u.isBlocked).firstOrNull;
  List<CartLine> get cart => user?.cart ?? guestCart;
  Iterable<Product> get wishlistProducts {
    final wishlist = user?.wishlist;
    return wishlist == null
        ? const []
        : products.where((p) => wishlist.contains(p.id));
  }

  Product product(String id) => products.firstWhere((p) => p.id == id);
  Store store(String id) => stores.firstWhere((s) => s.id == id);
  String nextId(String prefix) => '$prefix-${++sequence}';
  ShopState clone() => ShopState.fromJson(jsonDecode(jsonEncode(toJson())));
  Json toJson() => {
    'stores': stores.map((e) => e.toJson()).toList(),
    'categories': categories.map((e) => e.toJson()).toList(),
    'products': products.map((e) => e.toJson()).toList(),
    'vouchers': vouchers.map((e) => e.toJson()).toList(),
    'users': users.map((e) => e.toJson()).toList(),
    'guestCart': guestCart.map((e) => e.toJson()).toList(),
    'orders': orders.map((e) => e.toJson()).toList(),
    'reviews': reviews.map((e) => e.toJson()).toList(),
    'checkoutRequests': checkoutRequests,
    'lab': lab.toJson(),
    'sessionId': sessionId,
    'sequence': sequence,
    'demoAddressesSeeded': demoAddressesSeeded,
    'catalogStockUpdated': catalogStockUpdated,
  };
}
