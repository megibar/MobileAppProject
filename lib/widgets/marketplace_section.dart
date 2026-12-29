import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/theme/app_theme.dart';
import '../models/product_listing.dart';
import '../providers/market_provider.dart';

class MarketplaceSection extends StatefulWidget {
  const MarketplaceSection({super.key});

  @override
  State<MarketplaceSection> createState() => _MarketplaceSectionState();
}

class _MarketplaceSectionState extends State<MarketplaceSection> {
  String _role = 'buyer';

  @override
  void initState() {
    super.initState();
    _loadRole();
  }

  Future<void> _loadRole() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      String resolved = 'buyer';

      final directRole =
          prefs.getString('user_role') ?? prefs.getString('flutter.user_role');
      if (directRole != null && directRole.trim().isNotEmpty) {
        resolved = directRole.trim().toLowerCase();
      }

      final rawUser = prefs.getString('auth_user_v1') ??
          prefs.getString('flutter.auth_user_v1');
      if (rawUser != null && rawUser.trim().isNotEmpty) {
        final decoded = jsonDecode(rawUser);
        if (decoded is Map) {
          final r = decoded['role']?.toString().trim().toLowerCase();
          if (r != null && r.isNotEmpty) {
            resolved = r;
          }
        }
      }

      if (!mounted) return;
      setState(() => _role = resolved);
    } catch (_) {}
  }

  bool get _isFarmer => _role == 'farmer';
  bool get _isBuyer => _role == 'buyer';

  Future<void> _showSellProductDialog(BuildContext context) async {
    if (!_isFarmer && _role != 'admin') {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Only farmers can list products for sale.')),
      );
      return;
    }

    final cropCtrl = TextEditingController(text: 'Teff');
    final marketCtrl = TextEditingController(text: 'Addis Ababa');
    final unitCtrl = TextEditingController(text: 'kg');
    final priceCtrl = TextEditingController();
    final qtyCtrl = TextEditingController();
    final formKey = GlobalKey<FormState>();

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Sell Product (Farmer)'),
        content: Form(
          key: formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: cropCtrl,
                  decoration: const InputDecoration(labelText: 'Crop (e.g. Teff)'),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Required' : null,
                ),
                TextFormField(
                  controller: marketCtrl,
                  decoration: const InputDecoration(labelText: 'Market'),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Required' : null,
                ),
                TextFormField(
                  controller: unitCtrl,
                  decoration: const InputDecoration(labelText: 'Unit (kg/quintal)'),
                ),
                TextFormField(
                  controller: priceCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Price per unit (ETB)'),
                  validator: (v) {
                    final n = double.tryParse(v ?? '');
                    if (n == null || n <= 0) return 'Enter valid price';
                    return null;
                  },
                ),
                TextFormField(
                  controller: qtyCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Quantity available'),
                  validator: (v) {
                    final n = double.tryParse(v ?? '');
                    if (n == null || n <= 0) return 'Enter valid quantity';
                    return null;
                  },
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppTheme.primaryGreen),
            onPressed: () async {
              if (!formKey.currentState!.validate()) return;
              try {
                await context.read<MarketProvider>().createProduct(
                      crop: cropCtrl.text,
                      market: marketCtrl.text,
                      unit: unitCtrl.text.trim().isEmpty ? 'kg' : unitCtrl.text,
                      pricePerUnit: double.parse(priceCtrl.text.trim()),
                      quantityAvailable: double.parse(qtyCtrl.text.trim()),
                    );
                if (ctx.mounted) Navigator.pop(ctx);
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Product listed & price synced.')),
                  );
                }
              } catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(e.toString().replaceFirst('Exception: ', '')),
                    ),
                  );
                }
              }
            },
            child: const Text('Publish'),
          ),
        ],
      ),
    );
  }

  Future<void> _showBuyDialog(BuildContext context, ProductListing item) async {
    if (!_isBuyer) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Only buyers can place orders.')),
      );
      return;
    }

    final qtyCtrl = TextEditingController(text: '1');
    final formKey = GlobalKey<FormState>();

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Buy ${item.crop}'),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Market: ${item.market}'),
              Text('Seller: ${item.farmerName}'),
              Text('Price: ${item.pricePerUnit.toStringAsFixed(2)} ETB/${item.unit}'),
              Text(
                'Available: ${item.quantityAvailable.toStringAsFixed(2)} ${item.unit}',
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: qtyCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Quantity to buy'),
                validator: (v) {
                  final n = double.tryParse(v ?? '');
                  if (n == null || n <= 0) return 'Enter valid quantity';
                  if (n > item.quantityAvailable) {
                    return 'Exceeds available stock';
                  }
                  return null;
                },
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppTheme.primaryGreen),
            onPressed: () async {
              if (!formKey.currentState!.validate()) return;
              try {
                await context.read<MarketProvider>().buyProduct(
                      productId: item.id,
                      quantity: double.parse(qtyCtrl.text.trim()),
                    );
                if (ctx.mounted) Navigator.pop(ctx);
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Order completed & stock updated.')),
                  );
                }
              } catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(e.toString().replaceFirst('Exception: ', '')),
                    ),
                  );
                }
              }
            },
            child: const Text('Confirm Order'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<MarketProvider>();
    final canSell = _isFarmer || _role == 'admin';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                'Direct Farmer Marketplace',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
              ),
            ),
            FilledButton.icon(
              onPressed: canSell ? () => _showSellProductDialog(context) : null,
              style: FilledButton.styleFrom(backgroundColor: AppTheme.primaryGreen),
              icon: const Icon(Icons.add, size: 18),
              label: Text(canSell ? 'Sell' : 'Farmer Only'),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (provider.isLoading && provider.products.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 16),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (provider.products.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(14),
              child: Text('No direct listings yet. Farmers can tap Sell to post.'),
            ),
          )
        else
          ...provider.products.map(
            (item) => Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                title: Text(
                  '${item.crop} — ${item.pricePerUnit.toStringAsFixed(2)} ETB/${item.unit}',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: Text(
                  '${item.market} • Seller: ${item.farmerName}\nStock: ${item.quantityAvailable.toStringAsFixed(2)} ${item.unit}',
                ),
                isThreeLine: true,
                trailing: FilledButton(
                  onPressed: (item.isSoldOut || !_isBuyer)
                      ? null
                      : () => _showBuyDialog(context, item),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppTheme.primaryGreen,
                  ),
                  child: Text(
                    item.isSoldOut
                        ? 'Sold Out'
                        : (_isBuyer ? 'Buy' : 'Buyer Only'),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
