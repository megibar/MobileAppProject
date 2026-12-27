import 'package:flutter/material.dart';
import '../core/theme/app_theme.dart';

class BrandLogo extends StatelessWidget {
  final double fontSize;
  final double iconSize;
  final bool showIcon;

  const BrandLogo({
    super.key,
    this.fontSize = 34,
    this.iconSize = 36,
    this.showIcon = true,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (showIcon) ...[
          Icon(Icons.eco, color: AppTheme.primaryGreen, size: iconSize),
          const SizedBox(width: 6),
        ],
        RichText(
          text: TextSpan(
            style: TextStyle(
              fontSize: fontSize,
              fontWeight: FontWeight.bold,
            ),
            children: const [
              TextSpan(
                text: 'Ethio',
                style: TextStyle(color: AppTheme.primaryGreen),
              ),
              TextSpan(
                text: 'Market',
                style: TextStyle(color: AppTheme.accentYellow),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
