import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/theme/app_theme.dart';
import '../models/market_price.dart';
import '../providers/market_provider.dart';

class ComparePricesScreen extends StatefulWidget {
  const ComparePricesScreen({super.key});

  @override
  State<ComparePricesScreen> createState() => _ComparePricesScreenState();
}

class _ComparePricesScreenState extends State<ComparePricesScreen> {
  String _selectedCrop = 'All Products';
  String _selectedMarket = 'All Markets';
  DateTime? _selectedDate;

  static const List<Color> _barColors = [
    Color(0xFF1E7E34), // Green
    Color(0xFF2563EB), // Blue
    Color(0xFFF59E0B), // Orange
    Color(0xFF7C3AED), // Purple
    Color(0xFF0D9488), // Teal
    Color(0xFFDC2626), // Red
  ];

  String _formatDate(DateTime date) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    return '${months[date.month - 1]} ${date.day}, ${date.year}';
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate ?? now,
      firstDate: DateTime(2024, 1, 1),
      lastDate: DateTime(now.year + 2, 12, 31),
    );
    if (picked != null) {
      setState(() => _selectedDate = picked);
    }
  }

  String _shortLabel(String label) {
    final lower = label.toLowerCase();
    if (lower.contains('addis')) return 'Addis\nAbaba';
    if (lower.contains('bahir')) return 'Bahir\nDar';
    if (lower.contains('dire')) return 'Dire\nDawa';
    return label;
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<MarketProvider>();
    final sourceItems = provider.approvedPrices;

    // Build both dropdowns purely from approved backend records
    final cropSet = <String>{'All Products'};
    final marketSet = <String>{'All Markets'};
    for (final item in sourceItems) {
      final product = item.product.trim();
      final market = item.market.trim();
      if (product.isNotEmpty) cropSet.add(product);
      if (market.isNotEmpty) marketSet.add(market);
    }
    final crops = cropSet.toList();
    final markets = marketSet.toList();

    if (!crops.contains(_selectedCrop)) _selectedCrop = 'All Products';
    if (!markets.contains(_selectedMarket)) _selectedMarket = 'All Markets';

    final dateFiltered = sourceItems.where((item) {
      if (_selectedDate == null) return true;
      final iso =
          '${_selectedDate!.year.toString().padLeft(4, '0')}-'
          '${_selectedDate!.month.toString().padLeft(2, '0')}-'
          '${_selectedDate!.day.toString().padLeft(2, '0')}';
      return item.date.contains(iso);
    }).toList();

    // Mode:
    // - If a specific Market is chosen (and Crop is 'All Products'), compare PRODUCTS inside that market.
    // - Otherwise, compare MARKETS for the selected crop (or all products).
    final bool compareProductsInMarket =
        _selectedMarket != 'All Markets' && _selectedCrop == 'All Products';

    final filtered = dateFiltered.where((item) {
      final matchesCrop = _selectedCrop == 'All Products' ||
          item.product.toLowerCase().trim() ==
              _selectedCrop.toLowerCase().trim();
      final matchesMarket = _selectedMarket == 'All Markets' ||
          item.market.toLowerCase().trim() ==
              _selectedMarket.toLowerCase().trim();
      return matchesCrop && matchesMarket;
    }).toList();

    final Map<String, List<double>> grouped = {};
    for (final MarketPrice item in filtered) {
      final key = compareProductsInMarket
          ? (item.product.trim().isEmpty ? 'Unknown' : item.product.trim())
          : (item.market.trim().isEmpty ? 'Unknown' : item.market.trim());
      grouped.putIfAbsent(key, () => []).add(item.price);
    }

    final List<MapEntry<String, double>> chartEntries = grouped.entries
        .map(
          (e) => MapEntry(
            e.key,
            e.value.reduce((a, b) => a + b) / e.value.length,
          ),
        )
        .toList();

    MapEntry<String, double>? highestEntry;
    for (final entry in chartEntries) {
      if (highestEntry == null || entry.value > highestEntry.value) {
        highestEntry = entry;
      }
    }

    final double maxVal = chartEntries.isEmpty
        ? 100
        : chartEntries.map((e) => e.value).reduce((a, b) => a > b ? a : b);
    final double maxY = ((maxVal * 1.25) / 1000).ceil() * 1000.0;
    final double safeMaxY = maxY <= 0 ? 1000.0 : maxY;
    final double intervalY = safeMaxY / 4;

    return Scaffold(
      backgroundColor: const Color(0xFFF6F8F7),
      appBar: AppBar(
        backgroundColor: AppTheme.primaryGreen,
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        title: const Text(
          'Compare Prices',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: provider.isLoading
                ? null
                : () => provider.loadPrices(includePending: true),
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            children: [
              Expanded(
                child: _FilterDropdown(
                  value: _selectedCrop,
                  items: crops,
                  onChanged: (val) {
                    if (val != null) setState(() => _selectedCrop = val);
                  },
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _FilterDropdown(
                  value: _selectedMarket,
                  items: markets,
                  onChanged: (val) {
                    if (val != null) setState(() => _selectedMarket = val);
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Center(
            child: InkWell(
              onTap: _pickDate,
              borderRadius: BorderRadius.circular(14),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFFD6DDD8)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.calendar_month_outlined,
                      size: 19,
                      color: Colors.black54,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      _selectedDate == null
                          ? 'All Dates'
                          : _formatDate(_selectedDate!),
                      style: const TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF1A241E),
                      ),
                    ),
                    if (_selectedDate != null) ...[
                      const SizedBox(width: 8),
                      GestureDetector(
                        onTap: () => setState(() => _selectedDate = null),
                        child: const Icon(
                          Icons.close,
                          size: 17,
                          color: Colors.black54,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.fromLTRB(12, 22, 16, 12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFE2E8E4)),
            ),
            child: chartEntries.isEmpty
                ? const SizedBox(
                    height: 270,
                    child: Center(
                      child: Text(
                        'No comparison data for this filter.',
                        style: TextStyle(color: Colors.black54),
                      ),
                    ),
                  )
                : SizedBox(
                    height: 280,
                    child: BarChart(
                      BarChartData(
                        maxY: safeMaxY,
                        minY: 0,
                        gridData: FlGridData(
                          show: true,
                          drawVerticalLine: false,
                          horizontalInterval: intervalY,
                          getDrawingHorizontalLine: (_) => const FlLine(
                            color: Color(0xFFE4E9E6),
                            strokeWidth: 1,
                          ),
                        ),
                        borderData: FlBorderData(
                          show: true,
                          border: const Border(
                            left: BorderSide(color: Color(0xFFD0D8D3)),
                            bottom: BorderSide(color: Color(0xFFD0D8D3)),
                            top: BorderSide.none,
                            right: BorderSide.none,
                          ),
                        ),
                        titlesData: FlTitlesData(
                          topTitles: const AxisTitles(
                            sideTitles: SideTitles(showTitles: false),
                          ),
                          rightTitles: const AxisTitles(
                            sideTitles: SideTitles(showTitles: false),
                          ),
                          leftTitles: AxisTitles(
                            sideTitles: SideTitles(
                              showTitles: true,
                              reservedSize: 46,
                              interval: intervalY,
                              getTitlesWidget: (value, meta) {
                                final k = value / 1000;
                                final label = value == 0
                                    ? '0'
                                    : '${k.toStringAsFixed(k % 1 == 0 ? 0 : 1)}K';
                                return Text(
                                  label,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: Colors.black54,
                                  ),
                                );
                              },
                            ),
                          ),
                          bottomTitles: AxisTitles(
                            sideTitles: SideTitles(
                              showTitles: true,
                              reservedSize: 42,
                              getTitlesWidget: (value, meta) {
                                final index = value.toInt();
                                if (index < 0 || index >= chartEntries.length) {
                                  return const SizedBox.shrink();
                                }
                                return Padding(
                                  padding: const EdgeInsets.only(top: 6),
                                  child: Text(
                                    _shortLabel(chartEntries[index].key),
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w600,
                                      color: Color(0xFF1A241E),
                                      height: 1.15,
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                        ),
                        barGroups: List.generate(chartEntries.length, (index) {
                          final entry = chartEntries[index];
                          final color = _barColors[index % _barColors.length];
                          return BarChartGroupData(
                            x: index,
                            showingTooltipIndicators: const [0],
                            barRods: [
                              BarChartRodData(
                                toY: entry.value,
                                width: 34,
                                color: color,
                                borderRadius: const BorderRadius.vertical(
                                  top: Radius.circular(6),
                                ),
                              ),
                            ],
                          );
                        }),
                        barTouchData: BarTouchData(
                          enabled: true,
                          touchTooltipData: BarTouchTooltipData(
                            getTooltipColor: (_) => Colors.transparent,
                            tooltipPadding: EdgeInsets.zero,
                            tooltipMargin: 4,
                            getTooltipItem: (group, groupIndex, rod, rodIndex) {
                              return BarTooltipItem(
                                rod.toY.toStringAsFixed(0),
                                const TextStyle(
                                  color: Color(0xFF1A241E),
                                  fontWeight: FontWeight.w700,
                                  fontSize: 12,
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                    ),
                  ),
          ),
          const SizedBox(height: 12),
          Text(
            compareProductsInMarket
                ? 'Average price by product in $_selectedMarket'
                : 'Average price across markets',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 13, color: Colors.black54),
          ),
          const SizedBox(height: 16),
          if (highestEntry != null)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF6D6),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.lightbulb,
                    color: Color(0xFFF59E0B),
                    size: 28,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: RichText(
                      text: TextSpan(
                        style: const TextStyle(
                          fontSize: 14.5,
                          color: Color(0xFF1A241E),
                          height: 1.3,
                        ),
                        children: [
                          TextSpan(
                            text: highestEntry.key,
                            style: const TextStyle(fontWeight: FontWeight.w800),
                          ),
                          TextSpan(
                            text: compareProductsInMarket
                                ? ' has the highest average price in $_selectedMarket.'
                                : ' has the highest average price for ',
                          ),
                          if (!compareProductsInMarket)
                            TextSpan(
                              text: _selectedCrop == 'All Products'
                                  ? 'all products.'
                                  : '$_selectedCrop.',
                              style: const TextStyle(fontWeight: FontWeight.w800),
                            ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _FilterDropdown extends StatelessWidget {
  final String value;
  final List<String> items;
  final ValueChanged<String?> onChanged;

  const _FilterDropdown({
    required this.value,
    required this.items,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFD6DDD8)),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: value,
          isExpanded: true,
          icon: const Icon(Icons.keyboard_arrow_down),
          items: items
              .map(
                (item) => DropdownMenuItem<String>(
                  value: item,
                  child: Text(
                    item,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
              )
              .toList(),
          onChanged: onChanged,
        ),
      ),
    );
  }
}
