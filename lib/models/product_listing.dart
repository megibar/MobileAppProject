class ProductListing {
  final int id;
  final int farmerId;
  final String farmerName;
  final String crop;
  final String market;
  final String unit;
  final double pricePerUnit;
  final double quantityAvailable;
  final String status;

  const ProductListing({
    required this.id,
    required this.farmerId,
    required this.farmerName,
    required this.crop,
    required this.market,
    required this.unit,
    required this.pricePerUnit,
    required this.quantityAvailable,
    required this.status,
  });

  factory ProductListing.fromJson(Map<String, dynamic> json) {
    final farmer = json['farmer'] as Map<String, dynamic>?;
    return ProductListing(
      id: (json['id'] as num?)?.toInt() ?? 0,
      farmerId: (json['farmer_id'] as num?)?.toInt() ?? 0,
      farmerName: farmer?['name']?.toString() ?? 'Farmer',
      crop: json['crop']?.toString() ?? '',
      market: json['market']?.toString() ?? '',
      unit: json['unit']?.toString() ?? 'kg',
      pricePerUnit: double.tryParse(json['price_per_unit'].toString()) ?? 0.0,
      quantityAvailable:
          double.tryParse(json['quantity_available'].toString()) ?? 0.0,
      status: json['status']?.toString() ?? 'approved',
    );
  }

  bool get isSoldOut => quantityAvailable <= 0 || status == 'sold_out';
}
