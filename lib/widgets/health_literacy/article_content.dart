import 'package:flutter/material.dart';

import '../../localization/app_translations.dart';
import '../../theme/app_theme.dart';

class HealthArticleViewer extends StatelessWidget {
  final String imageUrl;
  final String title;
  final String source;
  final String content;
  final List<String> tags;
  final VoidCallback? onOpenSource;

  const HealthArticleViewer({
    super.key,
    required this.imageUrl,
    required this.title,
    required this.source,
    required this.content,
    required this.tags,
    this.onOpenSource,
  });

  Widget _fallbackThumbnail() => Image.asset(
    'assets/images/Health Literacy Picture Thumbnaik.jpeg',
    width: double.infinity,
    height: double.infinity,
    fit: BoxFit.cover,
  );

  Widget _thumbnail() {
    if (imageUrl.isEmpty) return _fallbackThumbnail();

    return Image.network(
      imageUrl,
      width: double.infinity,
      height: double.infinity,
      fit: BoxFit.cover,
      loadingBuilder: (context, child, progress) => progress == null
          ? child
          : const Center(child: CircularProgressIndicator()),
      errorBuilder: (_, _, _) => _fallbackThumbnail(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final thumbnailHeight = (MediaQuery.sizeOf(context).width * 0.56)
        .clamp(180.0, 300.0)
        .toDouble();

    return Theme(
      data: AppTheme.lightTheme,
      child: Dialog.fullscreen(
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.only(left: 16, right: 4),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppTheme.text,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: context.tr('Close'),
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1, color: AppTheme.border),
              Expanded(
                child: Scrollbar(
                  child: SingleChildScrollView(
                    key: const ValueKey('health-article-scroll'),
                    padding: const EdgeInsets.only(bottom: 28),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(
                          key: const ValueKey('article-viewer-thumbnail'),
                          width: double.infinity,
                          height: thumbnailHeight,
                          child: _thumbnail(),
                        ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                title,
                                style: const TextStyle(
                                  color: AppTheme.text,
                                  fontSize: 23,
                                  height: 1.25,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                              if (source.isNotEmpty) ...[
                                const SizedBox(height: 8),
                                Text(
                                  source,
                                  style: const TextStyle(
                                    color: AppTheme.mutedText,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                              if (tags.isNotEmpty) ...[
                                const SizedBox(height: 14),
                                Wrap(
                                  spacing: 6,
                                  runSpacing: 6,
                                  children: [
                                    for (final tag in tags)
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 4,
                                        ),
                                        decoration: BoxDecoration(
                                          color: AppTheme.success.withValues(
                                            alpha: 0.12,
                                          ),
                                          borderRadius: BorderRadius.circular(
                                            999,
                                          ),
                                        ),
                                        child: Text(
                                          tag,
                                          style: const TextStyle(
                                            color: AppTheme.success,
                                            fontSize: 11,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              ],
                              const SizedBox(height: 20),
                              SelectionArea(
                                child: Text(
                                  content,
                                  style: const TextStyle(
                                    color: AppTheme.text,
                                    fontSize: 15,
                                    height: 1.6,
                                  ),
                                ),
                              ),
                              if (onOpenSource != null) ...[
                                const SizedBox(height: 22),
                                OutlinedButton.icon(
                                  onPressed: onOpenSource,
                                  icon: const Icon(Icons.open_in_new),
                                  label: Text(context.tr('Read more')),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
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
