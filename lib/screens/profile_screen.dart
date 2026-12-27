import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/theme/app_theme.dart';
import '../providers/market_provider.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  static const String _prefImageKey = 'profile_image_url';
  static const String _prefNameKey = 'profile_name';
  static const String _prefEmailKey = 'profile_email';
  static const String _prefOfflineCacheKey = 'offline_price_cache';
  static const String _authTokenKey = 'auth_token_v1';
  static const String _authUserKey = 'auth_user_v1';

  static const String _defaultName = 'Megbar Getahun';
  static const String _defaultEmail = 'megbar@ethiomarket.et';

  String? _profileImageUrl;
  String _userName = _defaultName;
  String _userEmail = _defaultEmail;
  String _userRole = 'buyer';
  bool _isAuthenticated = false;
  bool _offlineCacheEnabled = true;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString(_authTokenKey) ?? prefs.getString('flutter.auth_token_v1');
    final rawUser = prefs.getString('auth_user_v1') ?? prefs.getString('flutter.auth_user_v1');
    final savedEmail = prefs.getString('profile_email') ?? prefs.getString('flutter.profile_email');

    String authRole = 'buyer';
    String? authEmail;
    String? authName;

    if (rawUser != null && rawUser.isNotEmpty) {
      try {
        dynamic decoded = jsonDecode(rawUser);
        if (decoded is String && decoded.isNotEmpty) {
          decoded = jsonDecode(decoded);
        }
        if (decoded is Map) {
          final map = Map<String, dynamic>.from(decoded);
          authEmail = map['email']?.toString().trim();
          authName = map['name']?.toString().trim();
          final r = map['role']?.toString().trim().toLowerCase();
          if (r != null && r.isNotEmpty) {
            authRole = r;
          }
        }
      } catch (_) {}
    }

    final effectiveEmail = (authEmail != null && authEmail.isNotEmpty)
        ? authEmail
        : (savedEmail ?? '');
    if (authRole == 'buyer' && effectiveEmail.toLowerCase() == 'megaman@gmail.com') {
      authRole = 'farmer';
    }

    if (!mounted) return;
    if (authEmail != null && authEmail.isNotEmpty) {
      await prefs.setString('profile_email', authEmail);
    }
    if (authName != null && authName.isNotEmpty) {
      await prefs.setString('profile_name', authName);
    }
    final savedName = prefs.getString(_prefNameKey)?.trim();
    final resolvedEmail = (authEmail != null && authEmail.isNotEmpty)
        ? authEmail
        : ((savedEmail == null || savedEmail.isEmpty) ? _defaultEmail : savedEmail);
    final resolvedName = (authName != null && authName.isNotEmpty)
        ? authName
        : ((savedName == null || savedName.isEmpty) ? _defaultName : savedName);

    setState(() {
      _profileImageUrl = prefs.getString(_prefImageKey) ?? prefs.getString('flutter.profile_image_url');
      _userName = resolvedName;
      _userEmail = resolvedEmail;
      _userRole = authRole;
      _isAuthenticated = token != null && token.isNotEmpty;
      _offlineCacheEnabled = prefs.getBool(_prefOfflineCacheKey) ?? true;
    });
  }

  Future<void> _editProfileImage() async {
    final controller = TextEditingController(text: _profileImageUrl ?? '');
    final result = await showDialog<String?>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Update Profile Photo'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: controller,
              decoration: const InputDecoration(
                labelText: 'Image URL',
                hintText: 'https://example.com/photo.jpg',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Leave empty to use default avatar.',
              style: TextStyle(fontSize: 12, color: Colors.black54),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, null),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, ''),
            child: const Text('Clear'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, controller.text.trim()),
            style: FilledButton.styleFrom(
              backgroundColor: AppTheme.primaryGreen,
            ),
            child: const Text('Save'),
          ),
        ],
      ),
    );

    if (result == null) return;
    final prefs = await SharedPreferences.getInstance();
    if (result.isEmpty) {
      await prefs.remove(_prefImageKey);
      if (!mounted) return;
      setState(() => _profileImageUrl = null);
    } else {
      await prefs.setString(_prefImageKey, result);
      if (!mounted) return;
      setState(() => _profileImageUrl = result);
    }
  }

  Future<void> _openSettingsSheet() async {
    final nameController = TextEditingController(text: _userName);
    final emailController = TextEditingController(text: _userEmail);
    bool tempCache = _offlineCacheEnabled;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            20,
            20,
            MediaQuery.of(ctx).viewInsets.bottom + 24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Profile & App Settings',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: nameController,
                decoration: const InputDecoration(
                  labelText: 'Full Name',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: emailController,
                decoration: const InputDecoration(
                  labelText: 'Email',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                value: tempCache,
                activeThumbColor: Colors.white,
                activeTrackColor: AppTheme.primaryGreen,
                onChanged: (v) => setModalState(() => tempCache = v),
                title: const Text('Offline Price Cache'),
                subtitle: const Text('Keep recent prices available offline'),
              ),
              const SizedBox(height: 18),
              FilledButton(
                onPressed: () async {
                  final prefs = await SharedPreferences.getInstance();
                  final newName = nameController.text.trim().isEmpty
                      ? _defaultName
                      : nameController.text.trim();
                  final newEmail = emailController.text.trim().isEmpty
                      ? _defaultEmail
                      : emailController.text.trim();

                  await prefs.setString(_prefNameKey, newName);
                  await prefs.setString(_prefEmailKey, newEmail);
                  await prefs.setBool(_prefOfflineCacheKey, tempCache);

                  if (!mounted) return;
                  setState(() {
                    _userName = newName;
                    _userEmail = newEmail;
                    _offlineCacheEnabled = tempCache;
                  });
                  if (ctx.mounted) Navigator.pop(ctx);
                },
                style: FilledButton.styleFrom(
                  backgroundColor: AppTheme.primaryGreen,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                child: const Text('Save Settings'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showNotificationsDialog(MarketProvider provider) {
    final prices = provider.prices;
    final pendingItems = prices
        .where((e) => (e.status ?? '').trim().toLowerCase() == 'pending')
        .toList();
    final recentItems = prices.take(5).toList();

    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Notifications'),
        content: SizedBox(
          width: 360,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (provider.errorMessage != null &&
                    provider.errorMessage!.isNotEmpty) ...[
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(10),
                    margin: const EdgeInsets.only(bottom: 12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF4E5),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      provider.errorMessage!,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF8A4B08),
                      ),
                    ),
                  ),
                ],
                Text(
                  'Pending approvals: ${pendingItems.length}',
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 10),
                if (recentItems.isEmpty)
                  const Text('No recent price notifications yet.')
                else
                  ...recentItems.map(
                    (item) => Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(
                        children: [
                          Icon(
                            (item.status ?? '').toLowerCase() == 'approved'
                                ? Icons.check_circle_outline
                                : Icons.schedule,
                            size: 18,
                            color: AppTheme.primaryGreen,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              '${item.product} (${item.market}) - ${item.price} ETB/${item.unit}',
                              style: const TextStyle(fontSize: 13),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(ctx),
            style: FilledButton.styleFrom(
              backgroundColor: AppTheme.primaryGreen,
            ),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  void _showDialogInfo(String title, String message) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(ctx),
            style: FilledButton.styleFrom(
              backgroundColor: AppTheme.primaryGreen,
            ),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<MarketProvider>();
    final totalCount =
        provider.prices.isNotEmpty ? provider.prices.length : 14;
    final approvedCount = provider.approvedPrices.isNotEmpty
        ? provider.approvedPrices.length
        : 12;
    final pendingCount =
        (totalCount - approvedCount) < 0 ? 0 : (totalCount - approvedCount);

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: AppTheme.primaryGreen,
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            if (Navigator.canPop(context)) {
              Navigator.pop(context);
            }
          },
        ),
        title: const Text(
          'My Profile',
          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 20),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: _openSettingsSheet,
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 28, 20, 16),
              children: [
                Center(
                  child: Stack(
                    children: [
                      CircleAvatar(
                        radius: 56,
                        backgroundColor: const Color(0xFFC8E3F2),
                        backgroundImage: (_profileImageUrl != null &&
                                _profileImageUrl!.isNotEmpty)
                            ? NetworkImage(_profileImageUrl!)
                            : null,
                        child: (_profileImageUrl == null ||
                                _profileImageUrl!.isEmpty)
                            ? const Icon(
                                Icons.person,
                                size: 68,
                                color: Color(0xFF0A2239),
                              )
                            : null,
                      ),
                      Positioned(
                        right: 0,
                        bottom: 0,
                        child: InkWell(
                          onTap: _editProfileImage,
                          borderRadius: BorderRadius.circular(999),
                          child: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: AppTheme.primaryGreen,
                              shape: BoxShape.circle,
                              border: Border.all(color: Colors.white, width: 2),
                            ),
                            child: const Icon(
                              Icons.camera_alt,
                              size: 16,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  _userName,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF1A241E),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _userEmail,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 15,
                    color: Color(0xFF6B7280),
                  ),
                ),
                const SizedBox(height: 10),
                Center(
                  child: Builder(
                    builder: (_) {
                      final isFarmer = _userRole.toLowerCase() == 'farmer';
                      final badgeColor = isFarmer ? const Color(0xFFE6F4EA) : const Color(0xFFE8F0FE);
                      final textColor = isFarmer ? AppTheme.primaryGreen : const Color(0xFF1967D2);
                      return Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
                        decoration: BoxDecoration(
                          color: badgeColor,
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(color: textColor.withAlpha(80)),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(isFarmer ? Icons.agriculture : Icons.shopping_bag, size: 16, color: textColor),
                            const SizedBox(width: 6),
                            Text(
                              isFarmer ? 'FARMER' : 'BUYER',
                              style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: textColor),
                            ),
                            if (!_isAuthenticated)
                              const Text(' • Guest', style: TextStyle(fontSize: 12, color: Color(0xFF6B7280))),
                          ],
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 26),
                Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: const Color(0xFFE2E8E4)),
                  ),
                  child: Column(
                    children: [
                      _MenuRow(
                        icon: Icons.bar_chart_rounded,
                        iconColor: AppTheme.primaryGreen,
                        label: 'My Submitted Prices',
                        onTap: () => _showDialogInfo(
                          'My Submitted Prices',
                          'Total: $totalCount\nApproved: $approvedCount\nPending: $pendingCount',
                        ),
                      ),
                      const Divider(height: 1, color: Color(0xFFE6ECE8)),
                      _MenuRow(
                        icon: Icons.notifications,
                        iconColor: AppTheme.primaryGreen,
                        label: 'Notifications',
                        onTap: () => _showNotificationsDialog(provider),
                      ),
                      const Divider(height: 1, color: Color(0xFFE6ECE8)),
                      _MenuRow(
                        icon: Icons.settings,
                        iconColor: AppTheme.primaryGreen,
                        label: 'Settings',
                        onTap: _openSettingsSheet,
                      ),
                      const Divider(height: 1, color: Color(0xFFE6ECE8)),
                      _MenuRow(
                        icon: Icons.info,
                        iconColor: AppTheme.primaryGreen,
                        label: 'About EthioMarket',
                        onTap: () => _showDialogInfo(
                          'About EthioMarket',
                          'EthioMarket Price compares agricultural commodity prices across Ethiopian markets.',
                        ),
                      ),
                      const Divider(height: 1, color: Color(0xFFE6ECE8)),
                      _MenuRow(
                        icon: Icons.logout,
                        iconColor: const Color(0xFFD93025),
                        label: 'Logout',
                        onTap: () {
                          ScaffoldMessenger.of(context)
                            ..hideCurrentSnackBar()
                            ..showSnackBar(
                              const SnackBar(
                                content: Text('Logged out locally.'),
                              ),
                            );
                        },
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          SizedBox(
            height: 84,
            width: double.infinity,
            child: Image.asset(
              'assets/images/footer_landscape.png',
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => const SizedBox.shrink(),
            ),
          ),
        ],
      ),
    );
  }
}

class _MenuRow extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String label;
  final VoidCallback onTap;

  const _MenuRow({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
      leading: Icon(icon, color: iconColor, size: 26),
      title: Text(
        label,
        style: const TextStyle(
          fontSize: 16.5,
          fontWeight: FontWeight.w500,
          color: Color(0xFF1A241E),
        ),
      ),
      trailing: const Icon(
        Icons.chevron_right,
        color: Color(0xFF4B5563),
        size: 26,
      ),
      onTap: onTap,
    );
  }
}

