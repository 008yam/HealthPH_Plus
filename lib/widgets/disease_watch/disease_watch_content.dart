import 'package:flutter/material.dart';

import '../../localization/app_translations.dart';
import '../../models/mobile_alert.dart';
import '../../theme/app_theme.dart';
import '../disease_alert_card.dart';

class DiseaseWatchContent extends StatefulWidget {
  final List<MobileAlert> alerts;
  final bool loading;
  final bool opening;
  final String? error;
  final bool hasMore;
  final Future<void> Function() onRefresh;
  final Future<void> Function() onRetry;
  final Future<void> Function() onLoadMore;
  final ValueChanged<MobileAlert> onOpen;
  final Key? searchKey;
  final Key? filterKey;

  const DiseaseWatchContent({
    super.key,
    required this.alerts,
    required this.loading,
    required this.opening,
    required this.error,
    required this.hasMore,
    required this.onRefresh,
    required this.onRetry,
    required this.onLoadMore,
    required this.onOpen,
    this.searchKey,
    this.filterKey,
  });

  @override
  State<DiseaseWatchContent> createState() => _DiseaseWatchContentState();
}

class _DiseaseWatchContentState extends State<DiseaseWatchContent> {
  final _searchController = TextEditingController();
  String _readFilter = 'all';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppTheme.lightTheme.colorScheme;
    final query = _searchController.text.trim().toLowerCase();

    final visibleAlerts = widget.alerts.where((alert) {
      final searchableText =
          '${alert.title} ${alert.regionName} '
                  '${alert.region} ${alert.message}'
              .toLowerCase();

      final matchesSearch = searchableText.contains(query);
      final matchesFilter =
          _readFilter == 'all' ||
          (_readFilter == 'unread'
              ? alert.readAt == null
              : alert.readAt != null);

      return matchesSearch && matchesFilter;
    }).toList();

    return RefreshIndicator(
      onRefresh: widget.onRefresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.zero,
        children: [
          Text(
            context.tr('Health Alerts'),
            style: const TextStyle(
              color: AppTheme.text,
              fontSize: 18,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 14),
          KeyedSubtree(
            key: widget.searchKey,
            child: TextField(
              controller: _searchController,
              onChanged: (_) => setState(() {}),
              style: TextStyle(color: colors.onSurface),
              decoration: InputDecoration(
                hintText: context.tr('Search alerts'),
                hintStyle: TextStyle(color: colors.onSurfaceVariant),
                prefixIcon: const Icon(Icons.search),
                filled: true,
                fillColor: AppTheme.surfaceSoft,
                suffixIcon: query.isEmpty
                    ? null
                    : IconButton(
                        tooltip: context.tr('Clear'),
                        onPressed: () {
                          _searchController.clear();
                          setState(() {});
                        },
                        icon: const Icon(Icons.close),
                      ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          _buildReadFilter(context),
          const SizedBox(height: 16),
          if (widget.opening) const LinearProgressIndicator(),
          if (widget.loading && widget.alerts.isEmpty)
            _buildLoadingState(context)
          else if (widget.error == null && visibleAlerts.isEmpty)
            _buildEmptyState(context, query),
          for (final alert in visibleAlerts)
            DiseaseAlertCard(
              alert: alert,
              onOpen: widget.opening ? null : () => widget.onOpen(alert),
            ),
          if (widget.error != null) _buildErrorState(context, colors),
          if (widget.hasMore && widget.error == null)
            TextButton(
              onPressed: widget.loading ? null : () => widget.onLoadMore(),
              child: Text(
                context.tr(widget.loading ? 'Loading...' : 'Load more'),
              ),
            ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _buildReadFilter(BuildContext context) {
    return KeyedSubtree(
      key: widget.filterKey,
      child: SizedBox(
        width: double.infinity,
        child: SegmentedButton<String>(
          expandedInsets: EdgeInsets.zero,
          showSelectedIcon: false,
          segments: [
            ButtonSegment(value: 'all', label: Text(context.tr('All alerts'))),
            ButtonSegment(value: 'unread', label: Text(context.tr('Unread'))),
            ButtonSegment(value: 'read', label: Text(context.tr('Read'))),
          ],
          selected: {_readFilter},
          onSelectionChanged: (selection) {
            setState(() => _readFilter = selection.single);
          },
          style: SegmentedButton.styleFrom(
            backgroundColor: const Color(0xFFEEF2F7),
            selectedBackgroundColor: Colors.white,
            selectedForegroundColor: AppTheme.primary,
            foregroundColor: AppTheme.mutedText,
            side: const BorderSide(color: AppTheme.border),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
          ),
        ),
      ),
    );
  }

  Widget _buildLoadingState(BuildContext context) {
    return Semantics(
      label: context.tr('Loading...'),
      child: Column(
        children: List.generate(
          3,
          (_) => Container(
            height: 108,
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppTheme.surfaceSoft,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppTheme.border),
            ),
            child: const Center(child: LinearProgressIndicator()),
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context, String query) {
    final isUnfiltered = query.isEmpty && _readFilter == 'all';

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 28),
      child: Text(
        context.tr(
          isUnfiltered ? 'No recent alerts right now.' : 'No matching alerts.',
        ),
        textAlign: TextAlign.center,
      ),
    );
  }

  Widget _buildErrorState(BuildContext context, ColorScheme colors) {
    return Column(
      children: [
        Text(
          context.tr(widget.error!),
          style: TextStyle(color: colors.error),
          textAlign: TextAlign.center,
        ),
        TextButton.icon(
          onPressed: widget.loading ? null : () => widget.onRetry(),
          icon: const Icon(Icons.refresh),
          label: Text(context.tr('Retry')),
        ),
      ],
    );
  }
}
