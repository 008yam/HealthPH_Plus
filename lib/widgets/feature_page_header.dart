import 'package:flutter/material.dart';

import '../localization/app_translations.dart';
import '../theme/app_theme.dart';
import '../theme/responsive.dart';

class FeaturePageHeader extends StatelessWidget {
  final String title;
  final String subtitle;
  final VoidCallback onBack;
  final Widget? trailing;

  const FeaturePageHeader({
    super.key,
    required this.title,
    required this.subtitle,
    required this.onBack,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    final compact = Responsive.isLandscapePhone(context);
    final logoHeight = compact
        ? 28.0
        : (Responsive.isTablet(context) ? 40.0 : 34.0);

    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.3,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              SizedBox.square(
                dimension: 44,
                child: IconButton(
                  tooltip: context.tr('Back'),
                  onPressed: onBack,
                  style: IconButton.styleFrom(
                    backgroundColor: AppTheme.primary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  icon: const Icon(Icons.chevron_left_rounded, size: 28),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Image.asset(
                    'assets/images/healthphplusbarlogo.png',
                    height: logoHeight,
                    fit: BoxFit.contain,
                  ),
                ),
              ),
              if (trailing != null) ...[const SizedBox(width: 8), trailing!],
            ],
          ),
          SizedBox(height: Responsive.verticalGap(context, 10, compact: 6)),
          Text(
            title,
            style: TextStyle(
              color: AppTheme.navy,
              fontSize: compact ? 19 : 21,
              fontWeight: FontWeight.bold,
            ),
          ),
          Text(
            subtitle,
            style: const TextStyle(
              color: AppTheme.navy,
              fontSize: 11,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}
