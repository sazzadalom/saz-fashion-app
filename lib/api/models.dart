/// Data models that mirror the backend's JSON responses.

double _toDouble(Object? value) => (value as num).toDouble();

/// One page of results from a paged endpoint.
class PageResult<T> {
  const PageResult({required this.items, required this.page, required this.totalPages});

  factory PageResult.fromJson(Map<String, dynamic> json, T Function(Map<String, dynamic>) parse) {
    final content = (json['content'] as List).cast<Map<String, dynamic>>();
    return PageResult(
      items: content.map(parse).toList(),
      page: json['page'] as int,
      totalPages: json['totalPages'] as int,
    );
  }

  final List<T> items;
  final int page;
  final int totalPages;
}

/// A product as shown in the catalogue list.
class ProductSummary {
  const ProductSummary({required this.id, required this.name});

  factory ProductSummary.fromJson(Map<String, dynamic> json) =>
      ProductSummary(id: json['id'] as int, name: json['name'] as String);

  final int id;
  final String name;
}

/// One purchasable size and colour of a product.
class Variant {
  const Variant({
    required this.id,
    required this.sku,
    required this.size,
    required this.colour,
    required this.price,
  });

  factory Variant.fromJson(Map<String, dynamic> json) => Variant(
        id: json['id'] as int,
        sku: json['sku'] as String,
        size: json['size'] as String,
        colour: json['colour'] as String,
        price: _toDouble(json['price']),
      );

  final int id;
  final String sku;
  final String size;
  final String colour;
  final double price;
}

/// A published product with all of its variants.
class ProductDetail {
  const ProductDetail({
    required this.id,
    required this.name,
    required this.description,
    required this.categoryName,
    required this.variants,
  });

  factory ProductDetail.fromJson(Map<String, dynamic> json) => ProductDetail(
        id: json['id'] as int,
        name: json['name'] as String,
        description: json['description'] as String?,
        categoryName: json['categoryName'] as String,
        variants: (json['variants'] as List)
            .map((v) => Variant.fromJson(v as Map<String, dynamic>))
            .toList(),
      );

  final int id;
  final String name;
  final String? description;
  final String categoryName;
  final List<Variant> variants;
}

/// One line in the cart. Prices come from the server.
class CartLine {
  const CartLine({
    required this.itemId,
    required this.variantId,
    required this.sku,
    required this.productName,
    required this.unitPrice,
    required this.quantity,
    required this.lineTotal,
  });

  factory CartLine.fromJson(Map<String, dynamic> json) => CartLine(
        itemId: json['itemId'] as int,
        variantId: json['variantId'] as int,
        sku: json['sku'] as String,
        productName: json['productName'] as String,
        unitPrice: _toDouble(json['unitPrice']),
        quantity: json['quantity'] as int,
        lineTotal: _toDouble(json['lineTotal']),
      );

  final int itemId;
  final int variantId;
  final String sku;
  final String productName;
  final double unitPrice;
  final int quantity;
  final double lineTotal;
}

class Cart {
  const Cart({required this.items, required this.total});

  factory Cart.fromJson(Map<String, dynamic> json) => Cart(
        items: (json['items'] as List)
            .map((i) => CartLine.fromJson(i as Map<String, dynamic>))
            .toList(),
        total: _toDouble(json['total']),
      );

  final List<CartLine> items;
  final double total;
}

class Address {
  const Address({
    required this.id,
    required this.line1,
    required this.city,
    required this.postalCode,
    required this.country,
    required this.defaultAddress,
    this.state,
  });

  factory Address.fromJson(Map<String, dynamic> json) => Address(
        id: json['id'] as int,
        line1: json['line1'] as String,
        city: json['city'] as String,
        state: json['state'] as String?,
        postalCode: json['postalCode'] as String,
        country: json['country'] as String,
        defaultAddress: json['defaultAddress'] as bool,
      );

  final int id;
  final String line1;
  final String city;
  final String? state;
  final String postalCode;
  final String country;
  final bool defaultAddress;
}

class OrderLine {
  const OrderLine({
    required this.sku,
    required this.quantity,
    required this.unitPrice,
    required this.lineTotal,
  });

  factory OrderLine.fromJson(Map<String, dynamic> json) => OrderLine(
        sku: json['sku'] as String,
        quantity: json['quantity'] as int,
        unitPrice: _toDouble(json['unitPrice']),
        lineTotal: _toDouble(json['lineTotal']),
      );

  final String sku;
  final int quantity;
  final double unitPrice;
  final double lineTotal;
}

/// An order. Status values: PENDING_PAYMENT, PAID, SHIPPED, CANCELLED.
class Order {
  const Order({
    required this.id,
    required this.status,
    required this.total,
    required this.items,
    this.trackingNumber,
  });

  factory Order.fromJson(Map<String, dynamic> json) => Order(
        id: json['id'] as int,
        status: json['status'] as String,
        total: _toDouble(json['total']),
        trackingNumber: json['trackingNumber'] as String?,
        items: (json['items'] as List)
            .map((i) => OrderLine.fromJson(i as Map<String, dynamic>))
            .toList(),
      );

  final int id;
  final String status;
  final double total;
  final String? trackingNumber;
  final List<OrderLine> items;

  bool get isAwaitingPayment => status == 'PENDING_PAYMENT';
}

/// What the frontend needs to open Razorpay Checkout.
class PaymentSession {
  const PaymentSession({
    required this.reference,
    required this.providerOrderId,
    required this.keyId,
    required this.amountInPaise,
    required this.currency,
  });

  factory PaymentSession.fromJson(Map<String, dynamic> json) => PaymentSession(
        reference: json['reference'] as String,
        providerOrderId: json['providerOrderId'] as String,
        keyId: json['keyId'] as String,
        amountInPaise: json['amountInPaise'] as int,
        currency: json['currency'] as String,
      );

  final String reference;
  final String providerOrderId;
  final String keyId;
  final int amountInPaise;
  final String currency;
}

class CheckoutResult {
  const CheckoutResult({
    required this.orderId,
    required this.status,
    required this.total,
    required this.payment,
  });

  factory CheckoutResult.fromJson(Map<String, dynamic> json) => CheckoutResult(
        orderId: json['orderId'] as int,
        status: json['status'] as String,
        total: _toDouble(json['total']),
        payment: json['payment'] == null
            ? null
            : PaymentSession.fromJson(json['payment'] as Map<String, dynamic>),
      );

  final int orderId;
  final String status;
  final double total;

  /// Null when a repeated checkout returns an order that already exists.
  final PaymentSession? payment;
}
