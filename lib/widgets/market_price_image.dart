import 'package:flutter/material.dart';
import '../models/market_price.dart';

class MarketPriceImage extends StatelessWidget {
  final MarketPrice item;
  final double? width;
  final double? height;

  const MarketPriceImage({
    super.key,
    required this.item,
    this.width,
    this.height,
  });

  @override
  Widget build(BuildContext context) {
    final candidate = (item.imageUrl ?? item.imageAsset ?? '').trim();
    if (candidate.startsWith('http://') || candidate.startsWith('https://')) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: Image.network(
          candidate,
          width: width,
          height: height,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => const Icon(Icons.image_not_supported),
        ),
      );
    }

    if (candidate.isNotEmpty) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: Image.asset(
          candidate,
          width: width,
          height: height,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => const Icon(Icons.image_not_supported),
        ),
      );
    }

    return const Icon(Icons.image_not_supported);
  }
}
