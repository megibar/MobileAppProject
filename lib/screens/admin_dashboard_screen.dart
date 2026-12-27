import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/theme/app_theme.dart';
import '../models/market_price.dart';
import '../providers/market_provider.dart';
import '../widgets/market_price_image.dart';

class AdminDashboardScreen extends StatelessWidget {
  final VoidCallback? onSeeAll;

  const AdminDashboardScreen({super.key, this.onSeeAll});

  bool _isApproved(MarketPrice item) =>
      (item.status ?? '').trim().toLowerCase() == 'approved';

  List<MarketPrice> _orderedSubmissions(List<MarketPrice> items) {
    final pending = <MarketPrice>[];
    final approved = <MarketPrice>[];
    for (final item in items) {
      if (_isApproved(item)) {
        approved.add(item);
      } else {
        pending.add(item);
      }
    }
    return [...pending, ...approved];
  }

  void _openAllSubmissionsSheet(BuildContext context, List<MarketPrice> items) {
    final ordered = _orderedSubmissions(items);

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) {
        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.68,
          minChildSize: 0.35,
          maxChildSize: 0.92,
          builder: (_, controller) {
            return Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'All Submissions (${ordered.length})',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.pop(sheetContext),
                        icon: const Icon(Icons.close),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Expanded(
                    child: ordered.isEmpty
                        ? const Center(
                            child: Text('No submissions available.'),
                          )
                        : ListView.builder(
                            controller: controller,
                            itemCount: ordered.length,
                            itemBuilder: (_, index) {
                              final item = ordered[index];
                              final approved = _isApproved(item);
                              return _SubmissionRowCard(
                                item: item,
                                onTap: approved
                                    ? () => _openEditDialog(sheetContext, item)
                                    : () => _confirmApproveDialog(
                                          sheetContext,
                                          item,
                                        ),
                                onApprove: approved
                                    ? null
                                    : () => _approveItem(sheetContext, item),
                                onEdit: () => _openEditDialog(sheetContext, item),
                                onDelete: () =>
                                    _confirmDeleteDialog(sheetContext, item),
                              );
                            },
                          ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _approveItem(BuildContext context, MarketPrice item) async {
    final id = item.id;
    if (id == null) return;

    final provider = context.read<MarketProvider>();
    final messenger = ScaffoldMessenger.of(context);

    try {
      await Future<void>.sync(() => provider.approvePrice(id));
      await provider.loadPrices(includePending: true);
      if (!context.mounted) return;
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text('Approved ${item.product} (${item.market})')),
        );
    } catch (e) {
      if (!context.mounted) return;
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text('Failed to approve ${item.product}: $e')),
        );
    }
  }

  Future<void> _confirmApproveDialog(
    BuildContext context,
    MarketPrice item,
  ) async {
    final unitLabel = (item.unit ?? 'unit').trim().isEmpty
        ? 'unit'
        : item.unit!.trim();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Approve Submission'),
        content: Text(
          'Approve ${item.product} - ${item.market} (${item.price.toStringAsFixed(0)} ETB / $unitLabel)?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppTheme.primaryGreen,
            ),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Approve'),
          ),
        ],
      ),
    );

    if (confirmed == true && context.mounted) {
      await _approveItem(context, item);
    }
  }

  Future<void> _openEditDialog(BuildContext context, MarketPrice item) async {
    final id = item.id;
    if (id == null) return;

    final productCtrl = TextEditingController(text: item.product);
    final marketCtrl = TextEditingController(text: item.market);
    final priceCtrl = TextEditingController(
      text: item.price % 1 == 0
          ? item.price.toStringAsFixed(0)
          : item.price.toString(),
    );
    final unitCtrl = TextEditingController(
      text: (item.unit ?? 'Quintal').trim().isEmpty
          ? 'Quintal'
          : item.unit!.trim(),
    );
    final dateCtrl = TextEditingController(text: item.date);
    String status =
        (item.status ?? 'pending').trim().toLowerCase() == 'approved'
            ? 'approved'
            : 'pending';

    final payload = await showDialog(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Edit Price Record'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: productCtrl,
                      decoration: const InputDecoration(labelText: 'Product'),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: marketCtrl,
                      decoration: const InputDecoration(labelText: 'Market'),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: priceCtrl,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(labelText: 'Price (ETB)'),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: unitCtrl,
                      decoration: const InputDecoration(labelText: 'Unit'),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: dateCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Date (YYYY-MM-DD)',
                      ),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: status,
                      decoration: const InputDecoration(labelText: 'Status'),
                      items: const [
                        DropdownMenuItem(
                          value: 'pending',
                          child: Text('Pending'),
                        ),
                        DropdownMenuItem(
                          value: 'approved',
                          child: Text('Approved'),
                        ),
                      ],
                      onChanged: (val) {
                        if (val != null) setDialogState(() => status = val);
                      },
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text('Cancel'),
                ),
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppTheme.primaryGreen,
                  ),
                  onPressed: () {
                    final parsedPrice = double.tryParse(priceCtrl.text.trim());
                    if (productCtrl.text.trim().isEmpty ||
                        marketCtrl.text.trim().isEmpty ||
                        parsedPrice == null ||
                        parsedPrice <= 0) {
                      return;
                    }
                    Navigator.pop(dialogContext, {
                      'product': productCtrl.text.trim(),
                      'market': marketCtrl.text.trim(),
                      'price': parsedPrice,
                      'unit': unitCtrl.text.trim().isEmpty
                          ? 'Quintal'
                          : unitCtrl.text.trim(),
                      'date': dateCtrl.text.trim(),
                      'status': status,
                    });
                  },
                  child: const Text('Save'),
                ),
              ],
            );
          },
        );
      },
    );

    productCtrl.dispose();
    marketCtrl.dispose();
    priceCtrl.dispose();
    unitCtrl.dispose();
    dateCtrl.dispose();

    if (payload == null || !context.mounted) return;

    final dynamic provider = context.read<MarketProvider>();
    final messenger = ScaffoldMessenger.of(context);

    try {
      await Future<void>.sync(() => provider.updatePrice(id, payload));
      await (provider.loadPrices(includePending: true) as Future<void>);
      if (!context.mounted) return;
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text('Updated ${payload['product']}')),
        );
    } catch (e) {
      if (!context.mounted) return;
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text('Failed to update record: $e')),
        );
    }
  }

  Future<void> _confirmDeleteDialog(
    BuildContext context,
    MarketPrice item,
  ) async {
    final id = item.id;
    if (id == null) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete Price Record'),
        content: Text(
          'Delete ${item.product} - ${item.market} (${item.price.toStringAsFixed(0)} ETB)? This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true || !context.mounted) return;

    final dynamic provider = context.read<MarketProvider>();
    final messenger = ScaffoldMessenger.of(context);

    try {
      await Future<void>.sync(() => provider.deletePrice(id));
      await (provider.loadPrices(includePending: true) as Future<void>);
      if (!context.mounted) return;
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text('Deleted ${item.product} (${item.market})')),
        );
    } catch (e) {
      if (!context.mounted) return;
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text('Failed to delete record: $e')),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<MarketProvider>();
    final allPrices = provider.prices;

    final uniqueMarkets = <String>{
      for (final item in allPrices)
        if (item.market.trim().isNotEmpty) item.market.trim().toLowerCase(),
    };
    final uniqueProducts = <String>{
      for (final item in allPrices)
        if (item.product.trim().isNotEmpty) item.product.trim().toLowerCase(),
    };

    final totalMarkets = uniqueMarkets.length;
    final totalProducts = uniqueProducts.length;
    final totalUsers = provider.usersCount ?? 0;
    final totalPrices = allPrices.length;

    final recentItems = _orderedSubmissions(allPrices).take(5).toList();

    return Scaffold(
      backgroundColor: const Color(0xFFFBFDFB),
      appBar: AppBar(
        title: const Text('Admin Dashboard'),
        actions: [
          IconButton(
            tooltip: 'Profile',
            onPressed: () {},
            icon: const Icon(Icons.account_circle_outlined),
          ),
          IconButton(
            tooltip: 'Refresh',
            onPressed: provider.isLoading
                ? null
                : () => provider.loadPrices(includePending: true),
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => provider.loadPrices(includePending: true),
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Row(
              children: [
                Expanded(
                  child: _StatCard(
                    title: 'Users',
                    value: '$totalUsers',
                    icon: Icons.groups_rounded,
                    backgroundColor: const Color(0xFFEEF3FF),
                    iconColor: const Color(0xFF1D63ED),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: _StatCard(
                    title: 'Products',
                    value: '$totalProducts',
                    icon: Icons.eco_rounded,
                    backgroundColor: const Color(0xFFECF7ED),
                    iconColor: const Color(0xFF1B8E3E),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: _StatCard(
                    title: 'Markets',
                    value: '$totalMarkets',
                    icon: Icons.storefront_rounded,
                    backgroundColor: const Color(0xFFFFF3E5),
                    iconColor: const Color(0xFFF59300),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: _StatCard(
                    title: 'Price Records',
                    value: '$totalPrices',
                    icon: Icons.description_rounded,
                    backgroundColor: const Color(0xFFF3EEFF),
                    iconColor: const Color(0xFF6F33E8),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Recent Submissions',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                TextButton.icon(
                  onPressed: onSeeAll ??
                      () => _openAllSubmissionsSheet(context, allPrices),
                  style: TextButton.styleFrom(
                    foregroundColor: AppTheme.primaryGreen,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 4,
                    ),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  icon: const Text(
                    'See All',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  label: const Icon(Icons.arrow_forward, size: 16),
                ),
              ],
            ),
            const SizedBox(height: 10),
            if (provider.isLoading && recentItems.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 28),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (recentItems.isEmpty)
              Card(
                elevation: 0,
                color: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                  side: const BorderSide(color: Color(0xFFE2E8E4)),
                ),
                child: const Padding(
                  padding: EdgeInsets.all(20),
                  child: Row(
                    children: [
                      Icon(
                        Icons.inbox_outlined,
                        color: AppTheme.primaryGreen,
                      ),
                      SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'No submissions available yet.',
                          style: TextStyle(color: Colors.black54),
                        ),
                      ),
                    ],
                  ),
                ),
              )
            else
              ...recentItems.map((item) {
                final approved = _isApproved(item);
                return _SubmissionRowCard(
                  item: item,
                  onTap: approved
                      ? () => _openEditDialog(context, item)
                      : () => _confirmApproveDialog(context, item),
                  onApprove: approved ? null : () => _approveItem(context, item),
                  onEdit: () => _openEditDialog(context, item),
                  onDelete: () => _confirmDeleteDialog(context, item),
                );
              }),
          ],
        ),
      ),
    );
  }
}

class _SubmissionRowCard extends StatelessWidget {
  final MarketPrice item;
  final VoidCallback? onTap;
  final VoidCallback? onApprove;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  const _SubmissionRowCard({
    required this.item,
    this.onTap,
    this.onApprove,
    this.onEdit,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final isApproved = (item.status ?? '').trim().toLowerCase() == 'approved';
    final unitLabel = (item.unit ?? 'unit').trim().isEmpty
        ? 'unit'
        : item.unit!.trim();

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: Color(0xFFE2E8E4)),
      ),
      child: ListTile(
        onTap: onTap,
        contentPadding:
            const EdgeInsets.only(left: 14, right: 6, top: 6, bottom: 6),
        leading: MarketPriceImage(item: item, width: 48, height: 48),
        title: Text(
          '${item.product} - ${item.market}',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        subtitle: Text(
          '${item.price.toStringAsFixed(0)} ETB / $unitLabel  |  ${item.date}',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(color: Colors.black54, fontSize: 13),
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _StatusChip(status: item.status),
            if (!isApproved && onApprove != null)
              IconButton(
                tooltip: 'Approve',
                visualDensity: VisualDensity.compact,
                onPressed: onApprove,
                icon: const Icon(
                  Icons.check_circle_outline,
                  color: AppTheme.primaryGreen,
                ),
              ),
            PopupMenuButton<String>(
              tooltip: 'Actions',
              onSelected: (value) {
                if (value == 'edit') onEdit?.call();
                if (value == 'delete') onDelete?.call();
              },
              itemBuilder: (_) => const [
                PopupMenuItem(
                  value: 'edit',
                  child: Row(
                    children: [
                      Icon(Icons.edit_outlined, size: 18),
                      SizedBox(width: 8),
                      Text('Edit'),
                    ],
                  ),
                ),
                PopupMenuItem(
                  value: 'delete',
                  child: Row(
                    children: [
                      Icon(Icons.delete_outline, size: 18, color: Colors.red),
                      SizedBox(width: 8),
                      Text('Delete', style: TextStyle(color: Colors.red)),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  final String? status;

  const _StatusChip({required this.status});

  @override
  Widget build(BuildContext context) {
    final isApproved = (status ?? '').trim().toLowerCase() == 'approved';
    final bgColor = isApproved
        ? const Color(0xFFE6F6EA)
        : AppTheme.accentYellow.withValues(alpha: 0.25);
    final fgColor =
        isApproved ? const Color(0xFF1B8E3E) : const Color(0xFF8A6500);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Text(
        isApproved ? 'Approved' : 'Pending',
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: fgColor,
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color backgroundColor;
  final Color iconColor;

  const _StatCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.backgroundColor,
    required this.iconColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 20),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Icon(icon, size: 38, color: iconColor),
          const SizedBox(height: 12),
          Text(
            value,
            style: const TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.bold,
              color: Color(0xFF1A241E),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 14,
              color: Colors.black54,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}
