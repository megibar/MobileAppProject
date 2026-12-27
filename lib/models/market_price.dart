class MarketPrice {
  final int id;
  final String product;
  final String market;
  final double price;
  final String unit;
  final String date;
  final String status;
  final String? imageUrl;
  final String? imageAsset;

  const MarketPrice({
    required this.id,
    required this.product,
    required this.market,
    required this.price,
    required this.unit,
    required this.date,
    required this.status,
    this.imageUrl,
    this.imageAsset,
  });

  factory MarketPrice.fromJson(Map<String, dynamic> json) {
    final rawPrice = json['price'];
    final parsedPrice = rawPrice is num
        ? rawPrice.toDouble()
        : double.tryParse(rawPrice?.toString() ?? '') ?? 0.0;

    final rawId = json['id'];
    final parsedId = rawId is int
        ? rawId
        : int.tryParse(rawId?.toString() ?? '') ?? 0;

    final rawImageUrl = json['image_url']?.toString().trim();
    final rawImageAsset = json['image_asset']?.toString().trim();

    String? normalizedUrl;
    String? normalizedAsset;

    if (rawImageUrl != null && rawImageUrl.isNotEmpty) {
      if (rawImageUrl.startsWith('http://') ||
          rawImageUrl.startsWith('https://')) {
        normalizedUrl = rawImageUrl;
      } else {
        normalizedAsset = rawImageUrl;
      }
    }

    if (rawImageAsset != null && rawImageAsset.isNotEmpty) {
      if (rawImageAsset.startsWith('http://') ||
          rawImageAsset.startsWith('https://')) {
        normalizedUrl ??= rawImageAsset;
      } else {
        normalizedAsset ??= rawImageAsset;
      }
    }

    return MarketPrice(
      id: parsedId,
      product: (json['product'] ?? '').toString().trim(),
      market: (json['market'] ?? '').toString().trim(),
      price: parsedPrice,
      unit: (json['unit'] ?? 'unit').toString().trim(),
      date: (json['date'] ?? '').toString().trim(),
      status: (json['status'] ?? 'Pending').toString().trim(),
      imageUrl: normalizedUrl,
      imageAsset: normalizedAsset,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'product': product,
      'market': market,
      'price': price,
      'unit': unit,
      'date': date,
      'status': status,
      'image_url': imageUrl,
      'image_asset': imageAsset,
    };
  }
}
