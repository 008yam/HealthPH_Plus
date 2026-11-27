import 'package:flutter/material.dart';

import '../../localization/app_translations.dart';
import '../../models/mobile_alert.dart';
import '../../theme/app_theme.dart';

Future<void> showDiseaseAlertDetailsDialog({
  required BuildContext context,
  required MobileAlert alert,
}) {
  return showDialog<void>(
    context: context,
    builder: (dialogContext) {
      final location = alert.regionName.isEmpty
          ? alert.region
          : alert.regionName;

      return Theme(
        data: AppTheme.lightTheme,
        child: AlertDialog(
          title: Text(alert.title),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(location),
                const SizedBox(height: 12),
                Text(
                  alert.message.isEmpty
                      ? dialogContext.tr(
                          'No additional alert details were provided.',
                        )
                      : alert.message,
                ),
                if (alert.publishedAt != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    MaterialLocalizations.of(
                      dialogContext,
                    ).formatMediumDate(alert.publishedAt!.toLocal()),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text(dialogContext.tr('Close')),
            ),
          ],
        ),
      );
    },
  );
}
