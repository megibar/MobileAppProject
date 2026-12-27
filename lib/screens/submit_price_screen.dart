import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/theme/app_theme.dart';
import '../providers/market_provider.dart';

class SubmitPriceScreen extends StatefulWidget {
  const SubmitPriceScreen({super.key});

  @override
  State<SubmitPriceScreen> createState() => _SubmitPriceScreenState();
}

class _SubmitPriceScreenState extends State<SubmitPriceScreen> {
  static const String _customOption = 'Other (Custom)...';

  final _formKey = GlobalKey<FormState>();
  final _priceController = TextEditingController();
  final _customProductController = TextEditingController();
  final _customMarketController = TextEditingController();

  String _selectedProduct = 'Maize';
  String _selectedMarket = 'Addis Ababa';
  String _selectedUnit = 'Kg';
  DateTime _selectedDate = DateTime.now();
  bool _isSubmitting = false;

  static const List<String> _products = [
    'Maize',
    'Teff',
    'Wheat',
    'Sorghum',
    'Barley',
    _customOption,
  ];

  static const List<String> _markets = [
    'Addis Ababa',
    'Hawassa',
    'Bahir Dar',
    'Adama',
    'Dilla',
    'Mekelle',
    _customOption,
  ];

  static const List<String> _units = ['Kg', 'Quintal', 'Bag'];

  bool get _isCustomProduct => _selectedProduct == _customOption;
  bool get _isCustomMarket => _selectedMarket == _customOption;

  @override
  void dispose() {
    _priceController.dispose();
    _customProductController.dispose();
    _customMarketController.dispose();
    super.dispose();
  }

  String _formatDisplayDate(DateTime date) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    return '${months[date.month - 1]} ${date.day}, ${date.year}';
  }

  String _formatIsoDate(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  String _resolveAssetPath(String product) {
    final name = product.toLowerCase().trim();
    if (name.contains('teff')) return 'assets/images/teff.jpg';
    if (name.contains('maize') || name.contains('corn')) {
      return 'assets/images/maize.jpg';
    }
    if (name.contains('wheat')) return 'assets/images/wheat.jpg';
    return 'assets/images/hero_grains.jpg';
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2024, 1, 1),
      lastDate: DateTime(now.year + 2, 12, 31),
    );
    if (picked != null) {
      setState(() => _selectedDate = picked);
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    final product = _isCustomProduct
        ? _customProductController.text.trim()
        : _selectedProduct.trim();
    final market = _isCustomMarket
        ? _customMarketController.text.trim()
        : _selectedMarket.trim();

    if (product.isEmpty || market.isEmpty) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('Please enter both product and market.')),
        );
      return;
    }

    final price = double.tryParse(_priceController.text.trim());
    if (price == null || price <= 0) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('Please enter a valid price.')),
        );
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      final provider = context.read<MarketProvider>();
      await provider.submitPrice(
        product: product,
        market: market,
        price: price,
        unit: _selectedUnit,
        date: _formatIsoDate(_selectedDate),
        imageAsset: _resolveAssetPath(product),
      );
      await provider.loadPrices(includePending: true);

      if (!mounted) return;
      _priceController.clear();
      _customProductController.clear();
      _customMarketController.clear();

      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              'Submitted $product ($market) - Pending admin approval',
            ),
          ),
        );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text('Submission failed: $e')));
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  Widget _buildRequiredLabel(String label) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: RichText(
        text: TextSpan(
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: Color(0xFF1A241E),
          ),
          children: [
            TextSpan(text: '$label '),
            const TextSpan(text: '*', style: TextStyle(color: Color(0xFFD93025))),
          ],
        ),
      ),
    );
  }

  InputDecoration _fieldDecoration({required Widget prefixIcon, String? hintText}) {
    return InputDecoration(
      hintText: hintText,
      prefixIcon: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: prefixIcon,
      ),
      prefixIconConstraints: const BoxConstraints(minWidth: 44, minHeight: 44),
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Color(0xFFD7DFD9)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Color(0xFFD7DFD9)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppTheme.primaryGreen, width: 1.6),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF6F8F7),
      appBar: AppBar(
        backgroundColor: AppTheme.primaryGreen,
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        title: const Text('Submit Price', style: TextStyle(fontWeight: FontWeight.w700)),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildRequiredLabel('Product'),
              DropdownButtonFormField<String>(
                initialValue: _selectedProduct,
                decoration: _fieldDecoration(
                  prefixIcon: const Icon(Icons.eco, color: AppTheme.primaryGreen, size: 22),
                ),
                items: _products
                    .map((p) => DropdownMenuItem(value: p, child: Text(p)))
                    .toList(),
                onChanged: (val) {
                  if (val != null) setState(() => _selectedProduct = val);
                },
              ),
              if (_isCustomProduct) ...[
                const SizedBox(height: 10),
                TextFormField(
                  controller: _customProductController,
                  decoration: _fieldDecoration(
                    hintText: 'Enter new product (e.g. Chickpea, Coffee)',
                    prefixIcon: const Icon(
                      Icons.add_circle_outline,
                      color: AppTheme.primaryGreen,
                      size: 22,
                    ),
                  ),
                  validator: (value) {
                    if (!_isCustomProduct) return null;
                    if (value == null || value.trim().isEmpty) {
                      return 'New product name is required';
                    }
                    return null;
                  },
                ),
              ],
              const SizedBox(height: 16),
              _buildRequiredLabel('Market Location'),
              DropdownButtonFormField<String>(
                initialValue: _selectedMarket,
                decoration: _fieldDecoration(
                  prefixIcon: const Icon(
                    Icons.location_on,
                    color: AppTheme.primaryGreen,
                    size: 22,
                  ),
                ),
                items: _markets
                    .map((m) => DropdownMenuItem(value: m, child: Text(m)))
                    .toList(),
                onChanged: (val) {
                  if (val != null) setState(() => _selectedMarket = val);
                },
              ),
              if (_isCustomMarket) ...[
                const SizedBox(height: 10),
                TextFormField(
                  controller: _customMarketController,
                  decoration: _fieldDecoration(
                    hintText: 'Enter new market (e.g. Gondar, Dire Dawa)',
                    prefixIcon: const Icon(
                      Icons.add_location_alt_outlined,
                      color: AppTheme.primaryGreen,
                      size: 22,
                    ),
                  ),
                  validator: (value) {
                    if (!_isCustomMarket) return null;
                    if (value == null || value.trim().isEmpty) {
                      return 'New market name is required';
                    }
                    return null;
                  },
                ),
              ],
              const SizedBox(height: 16),
              _buildRequiredLabel('Price (ETB)'),
              TextFormField(
                controller: _priceController,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: _fieldDecoration(
                  hintText: '29.5',
                  prefixIcon: Container(
                    width: 24,
                    height: 24,
                    alignment: Alignment.center,
                    decoration: const BoxDecoration(
                      color: Color(0xFFFBBF24),
                      shape: BoxShape.circle,
                    ),
                    child: const Text(
                      'ETB',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 9,
                      ),
                    ),
                  ),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Price is required';
                  }
                  final parsed = double.tryParse(value.trim());
                  if (parsed == null || parsed <= 0) {
                    return 'Enter a valid price';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              _buildRequiredLabel('Unit'),
              DropdownButtonFormField<String>(
                initialValue: _selectedUnit,
                decoration: _fieldDecoration(
                  prefixIcon: const Icon(
                    Icons.scale,
                    color: AppTheme.primaryGreen,
                    size: 22,
                  ),
                ),
                items: _units
                    .map((u) => DropdownMenuItem(value: u, child: Text(u)))
                    .toList(),
                onChanged: (val) {
                  if (val != null) setState(() => _selectedUnit = val);
                },
              ),
              const SizedBox(height: 16),
              _buildRequiredLabel('Date'),
              InkWell(
                onTap: _pickDate,
                borderRadius: BorderRadius.circular(14),
                child: InputDecorator(
                  decoration: _fieldDecoration(
                    prefixIcon: const Icon(
                      Icons.calendar_today_outlined,
                      color: Colors.black54,
                      size: 20,
                    ),
                  ),
                  child: Text(
                    _formatDisplayDate(_selectedDate),
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                      color: Color(0xFF1A241E),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              SizedBox(
                height: 54,
                child: ElevatedButton.icon(
                  onPressed: _isSubmitting ? null : _submit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primaryGreen,
                    foregroundColor: Colors.white,
                    elevation: 2,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  icon: _isSubmitting
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.send_rounded, size: 20),
                  label: Text(
                    _isSubmitting ? 'Submitting...' : 'Submit Price',
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
