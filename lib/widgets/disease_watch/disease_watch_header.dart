import 'package:flutter/material.dart';

import '../../localization/app_translations.dart';
import '../../theme/app_theme.dart';
import '../../theme/responsive.dart';

class DiseaseWatchHeader extends StatelessWidget {
  final bool loading;
  final VoidCallback onBack;
  final VoidCallback onRefresh;

  const DiseaseWatchHeader({
    super.key,
    required this.loading,
    required this.onBack,
    required this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    final pagePadding = Responsive.pagePadding(context);
    final headerRadius = Responsive.isLandscapePhone(context) ? 24.0 : 35.0;

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(headerRadius),
          bottomRight: Radius.circular(headerRadius),
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            pagePadding,
            10,
            pagePadding,
            Responsive.verticalGap(context, 20, compact: 12),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  ElevatedButton(
                    onPressed: onBack,
                    child: Text(context.tr('Back')),
                  ),
                  const Spacer(),
                  IconButton(
                    tooltip: context.tr('Refresh'),
                    onPressed: loading ? null : onRefresh,
                    icon: const Icon(Icons.refresh),
                  ),
                ],
              ),
              SizedBox(height: Responsive.verticalGap(context, 8)),
              Image.asset(
                'assets/images/healthphplusbarlogo.png',
                height: Responsive.logoHeight(context),
              ),
              SizedBox(height: Responsive.verticalGap(context, 8)),
              Text(
                context.tr('Disease Watch'),
                style: TextStyle(
                  color: AppTheme.navy,
                  fontSize: Responsive.isLandscapePhone(context) ? 19 : 21,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                context.tr('Track outbreaks and alerts'),
                style: const TextStyle(
                  color: AppTheme.navy,
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
