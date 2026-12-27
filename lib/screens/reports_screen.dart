import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/theme/app_theme.dart';
import '../providers/market_provider.dart';

class ReportsScreen extends StatelessWidget {
  const ReportsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<MarketProvider>();
    final items = provider.approvedPrices.isNotEmpty
        ? provider.approvedPrices
        : provider.prices;

    final totalCount = items.length;
    final avgPrice = totalCount == 0
        ? 0.0
        : items.map((e) => e.price).reduce((a, b) => a + b) / totalCount;
    final minPrice = totalCount == 0
        ? 0.0
        : items.map((e) => e.price).reduce((a, b) => a < b ? a : b);
    final maxPrice = totalCount == 0
        ? 0.0
        : items.map((e) => e.price).reduce((a, b) => a > b ? a : b);

    final Map<String, List<double>> groupedByCrop = {};
    for (final item in items) {
      groupedByCrop.putIfAbsent(item.product, () => []).add(item.price);
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF6F8F7),
      appBar: AppBar(
        backgroundColor: AppTheme.primaryGreen,
        foregroundColor: Colors.white,
        title: const Text('Market Reports'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: 1.45,
            children: [
              _ReportStatCard(
                title: 'Total Records',
                value: '$totalCount',
                icon: Icons.fact_check_outlined,
              ),
              _ReportStatCard(
                title: 'Average Price',
                value: '${avgPrice.toStringAsFixed(0)} ETB',
                icon: Icons.analytics_outlined,
              ),
              _ReportStatCard(
                title: 'Lowest Price',
                value: '${minPrice.toStringAsFixed(0)} ETB',
                icon: Icons.arrow_downward,
              ),
              _ReportStatCard(
                title: 'Highest Price',
                value: '${maxPrice.toStringAsFixed(0)} ETB',
                icon: Icons.arrow_upward,
              ),
            ],
          ),
          const SizedBox(height: 22),
          const Text(
            'Crop Summary Report',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 10),
          if (groupedByCrop.isEmpty)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(18),
                child: Text('No report data available yet.'),
              ),
            )
          else
            ...groupedByCrop.entries.map((entry) {
              final prices = entry.value;
              final cropAvg = prices.reduce((a, b) => a + b) / prices.length;
              return Card(
                margin: const EdgeInsets.only(bottom: 10),
                elevation: 0,
                color: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: const BorderSide(color: Color(0xFFE2E8E4)),
                ),
                child: ListTile(
                  leading: const CircleAvatar(
                    backgroundColor: Color(0xFFE8F5E9),
                    child: Icon(Icons.grass, color: AppTheme.primaryGreen),
                  ),
                  title: Text(
                    entry.key,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: Text('${prices.length} market entries'),
                  trailing: Text(
                    'Avg ${cropAvg.toStringAsFixed(0)} ETB',
                    style: const TextStyle(
                      color: AppTheme.primaryGreen,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }
}

class _ReportStatCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;

  const _ReportStatCard({
    required this.title,
    required this.value,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE2E8E4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Icon(icon, color: AppTheme.primaryGreen, size: 24),
          Text(
            value,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: Color(0xFF1A241E),
            ),
          ),
          Text(
            title,
            style: const TextStyle(fontSize: 12.5, color: Colors.black54),
          ),
        ],
      ),
    );
  }
}
