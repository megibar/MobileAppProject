import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../models/market_price.dart';
import '../models/product_listing.dart';

class MarketProvider extends ChangeNotifier {
  Future<String?> _resolveToken(String? token) async {
    if (token != null && token.isNotEmpty) return token;
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString('auth_token_v1');
    return (saved != null && saved.isNotEmpty) ? saved : null;
  }

  static const String _pricesCacheKey = 'ethiomarket_prices_cache_v1';
  static const String _cropImagesCacheKey = 'ethiomarket_crop_images_v1';
  static const String _usersCountCacheKey = 'ethiomarket_users_count_v1';

  String _apiUrl = 'http://127.0.0.1:8000/api/prices';

  List<MarketPrice> _prices = [];
  List<MarketPrice> _approvedPrices = [];
  List<ProductListing> _products = [];
  final Map<String, String> _cachedCropImages = {};
  int? _usersCount;
  bool _isLoading = false;
  bool _isProductsLoading = false;
  String? _errorMessage;

  List<MarketPrice> get prices => List.unmodifiable(_prices);
  List<MarketPrice> get approvedPrices => List.unmodifiable(_approvedPrices);
  List<ProductListing> get products => List.unmodifiable(_products);
  Map<String, String> get cachedCropImages =>
      Map.unmodifiable(_cachedCropImages);
  int? get usersCount => _usersCount;
  bool get isLoading => _isLoading;
  bool get isProductsLoading => _isProductsLoading;
  String? get errorMessage => _errorMessage;

  MarketProvider() {
    _init();
  }

  Future<void> _init() async {
    await _loadCachedData();
    await Future.wait([
      fetchPrices(includePending: true),
      fetchProducts(),
    ]);
  }

  String _baseApiRoot(String pricesUrl) {
    final uri = Uri.parse(pricesUrl);
    final path = uri.path;
    if (path.endsWith('/prices')) {
      final rootPath = path.substring(0, path.length - '/prices'.length);
      return uri.replace(path: rootPath, query: null).toString();
    }
    return uri.replace(query: null).toString();
  }

  List<MarketPrice> _deduplicatePrices(List<MarketPrice> items) {
    final deduped = <MarketPrice>[];
    final seen = <String>{};
    for (final item in items.reversed) {
      final key = [
        item.product.toLowerCase().trim(),
        item.market.toLowerCase().trim(),
        item.price.toStringAsFixed(2),
        item.unit.toLowerCase().trim(),
        (item.date ?? '').trim(),
      ].join('|');
      if (seen.add(key)) {
        deduped.add(item);
      }
    }
    return deduped.reversed.toList();
  }

  List<MarketPrice> _parsePricesList(List<dynamic> rawList) {
    final result = <MarketPrice>[];
    for (final entry in rawList) {
      if (entry is Map) {
        result.add(MarketPrice.fromJson(Map<String, dynamic>.from(entry)));
      }
    }
    return _deduplicatePrices(result);
  }

  Future<void> _loadCachedData() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      final rawImages = prefs.getString(_cropImagesCacheKey);
      if (rawImages != null && rawImages.isNotEmpty) {
        final decodedImages = jsonDecode(rawImages);
        if (decodedImages is Map) {
          _cachedCropImages
            ..clear()
            ..addAll(
              decodedImages.map(
                (key, value) => MapEntry(
                  key.toString().toLowerCase().trim(),
                  value.toString().trim(),
                ),
              ),
            );
        }
      }

      _usersCount = prefs.getInt(_usersCountCacheKey);

      final rawPrices = prefs.getString(_pricesCacheKey);
      if (rawPrices != null && rawPrices.isNotEmpty) {
        final decodedList = jsonDecode(rawPrices);
        if (decodedList is List) {
          final cachedItems = _parsePricesList(decodedList);
          if (cachedItems.isNotEmpty) {
            _prices = cachedItems;
            _approvedPrices = cachedItems
                .where(
                  (e) => (e.status ?? '').trim().toLowerCase() == 'approved',
                )
                .toList();
          }
        }
      }

      notifyListeners();
    } catch (_) {}
  }

  Future<void> _saveCaches(List<MarketPrice> items) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final cleanItems = _deduplicatePrices(items);

      for (final item in cleanItems) {
        final key = item.product.toLowerCase().trim();
        final path = (item.imageUrl ?? item.imageAsset)?.trim() ?? '';
        if (key.isNotEmpty && path.isNotEmpty) {
          _cachedCropImages[key] = path;
        }
      }
      await prefs.setString(
        _cropImagesCacheKey,
        jsonEncode(_cachedCropImages),
      );

      if (_usersCount != null) {
        await prefs.setInt(_usersCountCacheKey, _usersCount!);
      }

      final encodedList = cleanItems
          .map(
            (e) => {
              'id': e.id,
              'product': e.product,
              'market': e.market,
              'price': e.price,
              'unit': e.unit,
              'date': e.date,
              'status': e.status,
              'image_url': e.imageUrl,
              'image_asset': e.imageAsset,
            },
          )
          .toList();
      await prefs.setString(_pricesCacheKey, jsonEncode(encodedList));
    } catch (_) {}
  }

  Future<void> loadPrices({bool includePending = true}) async {
    await fetchPrices(includePending: includePending);
  }

  Future<void> fetchPrices({
    String? customUrl,
    bool includePending = false,
  }) async {
    final url = customUrl ?? _apiUrl;
    _apiUrl = url;
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final baseUri = Uri.parse(url);
      final queryParams = Map<String, String>.from(baseUri.queryParameters);
      if (includePending) {
        queryParams['include_pending'] = '1';
      }
      final uri = baseUri.replace(queryParameters: queryParams);

      final response = await http
          .get(uri, headers: const {'Accept': 'application/json'})
          .timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);
        final List<dynamic> rawList;

        if (decoded is List) {
          rawList = decoded;
        } else if (decoded is Map) {
          final map = Map<String, dynamic>.from(decoded);
          rawList = map['data'] is List
              ? map['data'] as List<dynamic>
              : <dynamic>[];

          final meta = map['meta'];
          if (meta is Map) {
            final rawUsers = meta['users_count'];
            if (rawUsers is num) {
              _usersCount = rawUsers.toInt();
            } else if (rawUsers != null) {
              _usersCount = int.tryParse(rawUsers.toString());
            }
          }
        } else {
          rawList = <dynamic>[];
        }

        final parsed = _parsePricesList(rawList);
        _prices = parsed;
        _approvedPrices = parsed
            .where(
              (e) => (e.status ?? '').trim().toLowerCase() == 'approved',
            )
            .toList();
        await _saveCaches(parsed);
      } else {
        _errorMessage = 'Server error (${response.statusCode})';
      }
    } catch (_) {
      _errorMessage = 'Offline mode: showing cached data';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> fetchProducts({String? token}) async {
    token = await _resolveToken(token);
    _isProductsLoading = true;
    notifyListeners();

    try {
      final root = _baseApiRoot(_apiUrl);
      final uri = Uri.parse('$root/products');
      final response = await http
          .get(
            uri,
            headers: {
              'Accept': 'application/json',
              if (token != null && token.isNotEmpty)
                'Authorization': 'Bearer $token',
            },
          )
          .timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);
        final List<dynamic> rawList;
        if (decoded is List) {
          rawList = decoded;
        } else if (decoded is Map && decoded['data'] is List) {
          rawList = decoded['data'] as List<dynamic>;
        } else {
          rawList = <dynamic>[];
        }

        _products = rawList
            .whereType()
            .map(
              (e) => ProductListing.fromJson(Map<String, dynamic>.from(e)),
            )
            .where((item) => !item.isSoldOut)
            .toList();
      }
    } catch (_) {
      // Keep existing products on network failure
    } finally {
      _isProductsLoading = false;
      notifyListeners();
    }
  }

  Future<void> createProduct({
    required String crop,
    required String market,
    required String unit,
    required double pricePerUnit,
    required double quantityAvailable,
    String? token,
  }) async {
    token = await _resolveToken(token);
    final root = _baseApiRoot(_apiUrl);
    final uri = Uri.parse('$root/products');

    final response = await http
        .post(
          uri,
          headers: {
            'Accept': 'application/json',
            'Content-Type': 'application/json',
            if (token != null && token.isNotEmpty)
              'Authorization': 'Bearer $token',
          },
          body: jsonEncode({
            'crop': crop.trim(),
            'market': market.trim(),
            'unit': unit.trim(),
            'price_per_unit': pricePerUnit,
            'quantity_available': quantityAvailable,
          }),
        )
        .timeout(const Duration(seconds: 10));

    if (response.statusCode != 200 && response.statusCode != 201) {
      throw Exception(
        'Create product failed (${response.statusCode}): ${response.body}',
      );
    }

    await Future.wait([
      fetchProducts(token: token),
      fetchPrices(includePending: true),
    ]);
  }

  Future<void> buyProduct({
    required int productId,
    required double quantity,
    String? token,
  }) async {
    token = await _resolveToken(token);
    final root = _baseApiRoot(_apiUrl);
    final uri = Uri.parse('$root/orders');

    final response = await http
        .post(
          uri,
          headers: {
            'Accept': 'application/json',
            'Content-Type': 'application/json',
            if (token != null && token.isNotEmpty)
              'Authorization': 'Bearer $token',
          },
          body: jsonEncode({
            'product_id': productId,
            'quantity': quantity,
          }),
        )
        .timeout(const Duration(seconds: 10));

    if (response.statusCode != 200 && response.statusCode != 201) {
      throw Exception(
        'Order failed (${response.statusCode}): ${response.body}',
      );
    }

    await fetchProducts(token: token);
  }

  Future<void> submitPrice({
    required String product,
    required String market,
    required double price,
    required String unit,
    required String date,
    String? imageAsset,
    String? imageUrl,
    String? token,
  }) async {
    final uri = Uri.parse(_apiUrl);

    final body = <String, dynamic>{
      'product': product.trim(),
      'market': market.trim(),
      'price': price,
      'unit': unit.trim(),
      'date': date.trim(),
      if (imageAsset != null && imageAsset.trim().isNotEmpty)
        'image_asset': imageAsset.trim(),
      if (imageUrl != null && imageUrl.trim().isNotEmpty)
        'image_url': imageUrl.trim(),
    };

    final response = await http
        .post(
          uri,
          headers: {
            'Accept': 'application/json',
            'Content-Type': 'application/json',
            if (token != null && token.isNotEmpty)
              'Authorization': 'Bearer $token',
          },
          body: jsonEncode(body),
        )
        .timeout(const Duration(seconds: 10));

    if (response.statusCode != 200 && response.statusCode != 201) {
      throw Exception('Submit failed (${response.statusCode}): ${response.body}');
    }

    await fetchPrices(includePending: true);
  }

  Future<void> approvePrice(int id, {String? token}) async {
    final root = _baseApiRoot(_apiUrl);
    final uri = Uri.parse('$root/prices/$id/approve');
    final response = await http
        .patch(
          uri,
          headers: {
            'Accept': 'application/json',
            if (token != null && token.isNotEmpty)
              'Authorization': 'Bearer $token',
          },
        )
        .timeout(const Duration(seconds: 10));

    if (response.statusCode != 200) {
      throw Exception('Approve failed (${response.statusCode})');
    }

    await fetchPrices(includePending: true);
  }

  Future<void> updatePrice(
    int id,
    Map<String, dynamic> payload, {
    String? token,
  }) async {
    final root = _baseApiRoot(_apiUrl);
    final uri = Uri.parse('$root/prices/$id');

    final headers = <String, String>{
      'Accept': 'application/json',
      'Content-Type': 'application/json',
      if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
    };

    var response = await http
        .put(uri, headers: headers, body: jsonEncode(payload))
        .timeout(const Duration(seconds: 10));

    if (response.statusCode == 405) {
      response = await http
          .patch(uri, headers: headers, body: jsonEncode(payload))
          .timeout(const Duration(seconds: 10));
    }

    if (response.statusCode != 200 && response.statusCode != 204) {
      throw Exception('Update failed (${response.statusCode}): ${response.body}');
    }

    await fetchPrices(includePending: true);
  }

  Future<void> deletePrice(int id, {String? token}) async {
    final root = _baseApiRoot(_apiUrl);
    final uri = Uri.parse('$root/prices/$id');

    final response = await http
        .delete(
          uri,
          headers: {
            'Accept': 'application/json',
            if (token != null && token.isNotEmpty)
              'Authorization': 'Bearer $token',
          },
        )
        .timeout(const Duration(seconds: 10));

    if (response.statusCode != 200 &&
        response.statusCode != 204 &&
        response.statusCode != 404) {
      throw Exception('Delete failed (${response.statusCode}): ${response.body}');
    }

    _prices = _prices.where((e) => e.id != id).toList();
    _approvedPrices = _approvedPrices.where((e) => e.id != id).toList();
    await _saveCaches(_prices);
    notifyListeners();

    await fetchPrices(includePending: true);
  }
}
