import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../models/market_price.dart';
import '../models/product_listing.dart';

class MarketApiService {
  // በ Ubuntu web-server ላይ ሲሠራ የ Laravel IP/port (ለምሳሌ http://127.0.0.1:8000/api)
  final String baseUrl;

  MarketApiService({this.baseUrl = 'http://127.0.0.1:8000/api'});

  static const _cacheKey = 'cached_market_prices_v1';
  static const _tokenKey = 'auth_token_v1';
  static const _userKey = 'auth_user_v1';

  Future<void> _saveAuth(String token, Map<String, dynamic> user) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_tokenKey, token);
    await prefs.setString(_userKey, jsonEncode(user));
  }

  Future<String?> getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_tokenKey);
  }

  Future<Map<String, dynamic>> register({
    required String name,
    required String email,
    required String password,
    String role = 'buyer',
  }) async {
    final uri = Uri.parse('$baseUrl/register');
    final response = await http
        .post(
          uri,
          headers: const {
            'Accept': 'application/json',
            'Content-Type': 'application/json',
          },
          body: jsonEncode({
            'name': name,
            'email': email,
            'password': password,
            'role': role.trim().toLowerCase(),
          }),
        )
        .timeout(const Duration(seconds: 10));

    final decoded = jsonDecode(response.body);

    if (response.statusCode != 200 && response.statusCode != 201) {
      final msg = decoded is Map<String, dynamic> && decoded['message'] != null
          ? decoded['message'].toString()
          : 'Registration failed (${response.statusCode})';
      throw Exception(msg);
    }

    final map = decoded as Map<String, dynamic>;
    final token = map['token']?.toString() ?? '';
    final user = (map['user'] as Map<String, dynamic>?) ?? {};
    if (token.isNotEmpty) {
      await _saveAuth(token, user);
    }
    return map;
  }

  Future<Map<String, dynamic>> login({
    required String email,
    required String password,
  }) async {
    final uri = Uri.parse('$baseUrl/login');
    final response = await http
        .post(
          uri,
          headers: const {
            'Accept': 'application/json',
            'Content-Type': 'application/json',
          },
          body: jsonEncode({
            'email': email,
            'password': password,
          }),
        )
        .timeout(const Duration(seconds: 10));

    final decoded = jsonDecode(response.body);

    if (response.statusCode != 200) {
      final msg = decoded is Map<String, dynamic> && decoded['message'] != null
          ? decoded['message'].toString()
          : 'Login failed (${response.statusCode})';
      throw Exception(msg);
    }

    final map = decoded as Map<String, dynamic>;
    final token = map['token']?.toString() ?? '';
    final user = (map['user'] as Map<String, dynamic>?) ?? {};
    if (token.isNotEmpty) {
      await _saveAuth(token, user);
    }
    return map;
  }

  List<MarketPrice> _parsePricesResponse(String body) {
    final decoded = jsonDecode(body);
    final List<dynamic> rawList;

    if (decoded is Map<String, dynamic> && decoded['data'] is List) {
      rawList = decoded['data'] as List<dynamic>;
    } else if (decoded is List<dynamic>) {
      rawList = decoded;
    } else {
      throw const FormatException('Unexpected prices response format');
    }

    return rawList
        .whereType<Map<String, dynamic>>()
        .map(MarketPrice.fromJson)
        .toList();
  }

  Future<List<MarketPrice>> fetchPrices({String? token}) async {
    final uri = Uri.parse('$baseUrl/prices');
    final authToken = token ?? await getToken();
    final response = await http
        .get(
          uri,
          headers: {
            'Accept': 'application/json',
            if (authToken != null && authToken.isNotEmpty)
              'Authorization': 'Bearer $authToken',
          },
        )
        .timeout(const Duration(seconds: 10));

    if (response.statusCode != 200) {
      throw Exception('Failed to load prices (${response.statusCode})');
    }

    final items = _parsePricesResponse(response.body);

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_cacheKey, response.body);
    return items;
  }

  Future<List<MarketPrice>> loadCachedPrices() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_cacheKey);
    if (raw == null || raw.isEmpty) return const [];

    try {
      return _parsePricesResponse(raw);
    } on FormatException {
      return const [];
    }
  }

  Future<void> submitPrice(MarketPrice price, {String? token}) async {
    final uri = Uri.parse('$baseUrl/prices');
    final authToken = token ?? await getToken();
    final response = await http
        .post(
          uri,
          headers: {
            'Accept': 'application/json',
            'Content-Type': 'application/json',
            if (authToken != null && authToken.isNotEmpty)
              'Authorization': 'Bearer $authToken',
          },
          body: jsonEncode(price.toJson()),
        )
        .timeout(const Duration(seconds: 10));

    if (response.statusCode != 200 && response.statusCode != 201) {
      throw Exception('Submit failed (${response.statusCode})');
    }
  }

  Future<List<ProductListing>> fetchProducts({
    String? crop,
    String? market,
    bool availableOnly = false,
  }) async {
    final query = <String, String>{};
    if (crop != null && crop.trim().isNotEmpty) query['crop'] = crop.trim();
    if (market != null && market.trim().isNotEmpty) query['market'] = market.trim();
    if (availableOnly) query['available_only'] = 'true';

    final uri = Uri.parse('$baseUrl/products').replace(
      queryParameters: query.isEmpty ? null : query,
    );
    final response = await http
        .get(uri, headers: const {'Accept': 'application/json'})
        .timeout(const Duration(seconds: 10));

    if (response.statusCode != 200) {
      throw Exception('Failed to load products (${response.statusCode})');
    }

    final decoded = jsonDecode(response.body);
    final List<dynamic> rawList = decoded is Map<String, dynamic> && decoded['data'] is List
        ? decoded['data'] as List<dynamic>
        : const [];

    return rawList
        .whereType<Map<String, dynamic>>()
        .map(ProductListing.fromJson)
        .toList();
  }

  Future<ProductListing> createProduct({
    required String crop,
    required String market,
    required String unit,
    required double pricePerUnit,
    required double quantityAvailable,
    String? token,
  }) async {
    final authToken = token ?? await getToken();
    final response = await http
        .post(
          Uri.parse('$baseUrl/products'),
          headers: {
            'Accept': 'application/json',
            'Content-Type': 'application/json',
            if (authToken != null && authToken.isNotEmpty)
              'Authorization': 'Bearer $authToken',
          },
          body: jsonEncode({
            'crop': crop,
            'market': market,
            'unit': unit,
            'price_per_unit': pricePerUnit,
            'quantity_available': quantityAvailable,
          }),
        )
        .timeout(const Duration(seconds: 10));

    final decoded = jsonDecode(response.body);
    if (response.statusCode != 200 && response.statusCode != 201) {
      final msg = decoded is Map<String, dynamic> && decoded['message'] != null
          ? decoded['message'].toString()
          : 'Failed to create product (${response.statusCode})';
      throw Exception(msg);
    }

    return ProductListing.fromJson(decoded['data'] as Map<String, dynamic>);
  }

  Future<Map<String, dynamic>> placeOrder({
    required int productId,
    required double quantity,
    String? token,
  }) async {
    final authToken = token ?? await getToken();
    final response = await http
        .post(
          Uri.parse('$baseUrl/orders'),
          headers: {
            'Accept': 'application/json',
            'Content-Type': 'application/json',
            if (authToken != null && authToken.isNotEmpty)
              'Authorization': 'Bearer $authToken',
          },
          body: jsonEncode({
            'product_id': productId,
            'quantity': quantity,
          }),
        )
        .timeout(const Duration(seconds: 10));

    final decoded = jsonDecode(response.body);
    if (response.statusCode != 200 && response.statusCode != 201) {
      final msg = decoded is Map<String, dynamic> && decoded['message'] != null
          ? decoded['message'].toString()
          : 'Order failed (${response.statusCode})';
      throw Exception(msg);
    }

    return decoded as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> fetchMyOrders({String? token}) async {
    final authToken = token ?? await getToken();
    final response = await http
        .get(
          Uri.parse('$baseUrl/orders/my'),
          headers: {
            'Accept': 'application/json',
            if (authToken != null && authToken.isNotEmpty)
              'Authorization': 'Bearer $authToken',
          },
        )
        .timeout(const Duration(seconds: 10));

    if (response.statusCode != 200) {
      throw Exception('Failed to load orders (${response.statusCode})');
    }

    return jsonDecode(response.body) as Map<String, dynamic>;
  }
}
