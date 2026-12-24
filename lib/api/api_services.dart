import 'api_client.dart';
import 'models.dart';

/// Groups every backend call by feature. Each method maps to one endpoint.

class AuthApi {
  AuthApi(this._api);
  final ApiClient _api;

  /// Returns the bearer token for a valid login.
  Future<String> login({required String email, required String password}) async {
    final json = await _api.post('/api/auth/login', body: {
      'email': email,
      'password': password,
    }) as Map<String, dynamic>;
    return json['accessToken'] as String;
  }

  Future<String> register({
    required String email,
    required String password,
    required String fullName,
    String? phone,
  }) async {
    final json = await _api.post('/api/auth/register', body: {
      'email': email,
      'password': password,
      'fullName': fullName,
      if (phone != null && phone.isNotEmpty) 'phone': phone,
    }) as Map<String, dynamic>;
    return json['accessToken'] as String;
  }
}

class CatalogApi {
  CatalogApi(this._api);
  final ApiClient _api;

  Future<PageResult<ProductSummary>> browse({int page = 0}) async {
    final json = await _api.get('/api/catalog/products', query: {
      'page': '$page',
      'size': '20',
    }) as Map<String, dynamic>;
    return PageResult.fromJson(json, ProductSummary.fromJson);
  }

  Future<ProductDetail> product(int productId) async {
    final json = await _api.get('/api/catalog/products/$productId') as Map<String, dynamic>;
    return ProductDetail.fromJson(json);
  }
}

class CartApi {
  CartApi(this._api);
  final ApiClient _api;

  Future<Cart> view() async =>
      Cart.fromJson(await _api.get('/api/cart') as Map<String, dynamic>);

  Future<Cart> add({required int variantId, required int quantity}) async => Cart.fromJson(
      await _api.post('/api/cart/items', body: {'variantId': variantId, 'quantity': quantity})
          as Map<String, dynamic>);

  Future<Cart> updateQuantity(int itemId, int quantity) async => Cart.fromJson(
      await _api.put('/api/cart/items/$itemId', body: {'quantity': quantity})
          as Map<String, dynamic>);

  Future<Cart> remove(int itemId) async =>
      Cart.fromJson(await _api.delete('/api/cart/items/$itemId') as Map<String, dynamic>);
}

class CustomerApi {
  CustomerApi(this._api);
  final ApiClient _api;

  Future<List<Address>> addresses() async {
    final list = await _api.get('/api/customers/me/addresses') as List;
    return list.map((a) => Address.fromJson(a as Map<String, dynamic>)).toList();
  }

  /// The first address saved becomes the default automatically.
  Future<Address> addAddress({
    required String line1,
    required String city,
    String? state,
    required String postalCode,
    required String country,
  }) async {
    final json = await _api.post('/api/customers/me/addresses', body: {
      'line1': line1,
      'city': city,
      if (state != null && state.isNotEmpty) 'state': state,
      'postalCode': postalCode,
      'country': country,
      'makeDefault': false,
    }) as Map<String, dynamic>;
    return Address.fromJson(json);
  }
}

class CheckoutApi {
  CheckoutApi(this._api);
  final ApiClient _api;

  /// The same [idempotencyKey] on a retry returns the existing order instead of creating another.
  Future<CheckoutResult> place({required int addressId, required String idempotencyKey}) async {
    final json = await _api.post(
      '/api/checkout',
      body: {'addressId': addressId},
      headers: {'Idempotency-Key': idempotencyKey},
    ) as Map<String, dynamic>;
    return CheckoutResult.fromJson(json);
  }
}

class OrdersApi {
  OrdersApi(this._api);
  final ApiClient _api;

  Future<PageResult<Order>> list({int page = 0}) async {
    final json = await _api.get('/api/orders', query: {
      'page': '$page',
      'size': '20',
    }) as Map<String, dynamic>;
    return PageResult.fromJson(json, Order.fromJson);
  }

  Future<Order> get(int orderId) async =>
      Order.fromJson(await _api.get('/api/orders/$orderId') as Map<String, dynamic>);

  Future<Order> cancel(int orderId) async =>
      Order.fromJson(await _api.post('/api/orders/$orderId/cancel') as Map<String, dynamic>);
}

class PaymentsApi {
  PaymentsApi(this._api);
  final ApiClient _api;

  /// Confirms the signature Razorpay returned. The order is paid only by the server's webhook.
  Future<bool> verify({
    required String orderId,
    required String paymentId,
    required String signature,
  }) async {
    final json = await _api.post('/api/payments/verify', body: {
      'razorpayOrderId': orderId,
      'razorpayPaymentId': paymentId,
      'razorpaySignature': signature,
    }) as Map<String, dynamic>;
    return json['verified'] as bool;
  }
}

/// All API groups in one place. Created once in main() and shared through Provider.
class Services {
  Services(ApiClient api)
      : auth = AuthApi(api),
        catalog = CatalogApi(api),
        cart = CartApi(api),
        customer = CustomerApi(api),
        checkout = CheckoutApi(api),
        orders = OrdersApi(api),
        payments = PaymentsApi(api);

  final AuthApi auth;
  final CatalogApi catalog;
  final CartApi cart;
  final CustomerApi customer;
  final CheckoutApi checkout;
  final OrdersApi orders;
  final PaymentsApi payments;
}
