import '../localization/app_translations.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class CoachMarkStep {
  final GlobalKey targetKey;
  final String title;
  final String description;
  final IconData icon;
  final Color color;

  const CoachMarkStep({
    required this.targetKey,
    required this.title,
    required this.description,
    required this.icon,
    required this.color,
  });
}

class CoachMark {
  static OverlayEntry? _activeEntry;

  static Future<void> show(
    BuildContext context, {
    required List<CoachMarkStep> steps,
    VoidCallback? onFinished,
  }) async {
    if (steps.isEmpty || !context.mounted) return;

    final availableSteps = steps
        .where((step) => step.targetKey.currentContext != null)
        .toList(growable: false);
    if (availableSteps.isEmpty) return;

    if (_activeEntry?.mounted == true) _activeEntry!.remove();
    _activeEntry = null;

    var currentIndex = 0;
    late OverlayEntry entry;
    var isClosed = false;

    await _scrollToTarget(availableSteps[currentIndex].targetKey);

    if (!context.mounted) return;

    void close() {
      if (isClosed) return;
      isClosed = true;
      if (entry.mounted) entry.remove();
      if (identical(_activeEntry, entry)) _activeEntry = null;
      onFinished?.call();
    }

    Future<void> moveTo(int index) async {
      currentIndex = index;
      await _scrollToTarget(availableSteps[currentIndex].targetKey);
      if (!isClosed) entry.markNeedsBuild();
    }

    Future<void> next() async {
      if (currentIndex == availableSteps.length - 1) {
        close();
        return;
      }
      await moveTo(currentIndex + 1);
    }

    Future<void> previous() async {
      if (currentIndex > 0) await moveTo(currentIndex - 1);
    }

    entry = OverlayEntry(
      builder: (context) {
        final step = availableSteps[currentIndex];
        final targetRect = _targetRect(step.targetKey);

        return _CoachMarkOverlay(
          step: step,
          targetRect: targetRect,
          currentStep: currentIndex + 1,
          totalSteps: availableSteps.length,
          onNext: next,
          onPrevious: currentIndex == 0 ? null : previous,
          onSkip: close,
        );
      },
    );

    _activeEntry = entry;
    Overlay.of(context, rootOverlay: true).insert(entry);
  }

  static Future<void> showOnce(
    BuildContext context, {
    required String discoveryKey,
    required List<CoachMarkStep> steps,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final storageKey = "coach_mark_seen_$discoveryKey";
    final hasSeen = prefs.getBool(storageKey) ?? false;

    if (hasSeen || !context.mounted) return;

    show(
      context,
      steps: steps,
      onFinished: () {
        prefs.setBool(storageKey, true);
      },
    );
  }

  static Future<void> _scrollToTarget(GlobalKey key) async {
    final targetContext = key.currentContext;
    if (targetContext == null) return;

    await Scrollable.ensureVisible(
      targetContext,
      duration: const Duration(milliseconds: 420),
      curve: Curves.easeInOutCubic,
      alignment: 0.22,
      alignmentPolicy: ScrollPositionAlignmentPolicy.explicit,
    );

    await Future<void>.delayed(const Duration(milliseconds: 80));
  }

  static Rect? _targetRect(GlobalKey key) {
    final renderObject = key.currentContext?.findRenderObject();

    if (renderObject is! RenderBox || !renderObject.hasSize) {
      return null;
    }

    final offset = renderObject.localToGlobal(Offset.zero);
    return offset & renderObject.size;
  }

  static Future<void> resetAllDiscoveries() async {
    final prefs = await SharedPreferences.getInstance();
    final discoveryKeys = prefs.getKeys().where(
      (key) => key.startsWith("coach_mark_seen_"),
    );

    for (final key in discoveryKeys) {
      await prefs.remove(key);
    }
  }
}

class _CoachMarkOverlay extends StatelessWidget {
  final CoachMarkStep step;
  final Rect? targetRect;
  final int currentStep;
  final int totalSteps;
  final VoidCallback onNext;
  final VoidCallback? onPrevious;
  final VoidCallback onSkip;

  const _CoachMarkOverlay({
    required this.step,
    required this.targetRect,
    required this.currentStep,
    required this.totalSteps,
    required this.onNext,
    required this.onPrevious,
    required this.onSkip,
  });

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final highlightedRect = targetRect?.inflate(8);
    final rawTop = highlightedRect == null
        ? size.height * 0.36
        : highlightedRect.bottom + 14;

    final cardTop = rawTop > size.height - 230
        ? ((highlightedRect?.top ?? 260) - 210)
              .clamp(72.0, size.height - 230.0)
              .toDouble()
        : rawTop.clamp(72.0, size.height - 230.0).toDouble();

    final cardWidth = size.width > 430 ? 360.0 : size.width - 32;

    return Material(
      key: const ValueKey('coach-mark-overlay'),
      color: Colors.transparent,
      child: Stack(
        children: [
          Positioned.fill(
            child: GestureDetector(
              onTap: onNext,
              child: Container(color: Colors.black.withValues(alpha: 0.56)),
            ),
          ),
          if (highlightedRect != null)
            Positioned(
              left: highlightedRect.left,
              top: highlightedRect.top,
              width: highlightedRect.width,
              height: highlightedRect.height,
              child: IgnorePointer(
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 260),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: step.color, width: 3),
                    boxShadow: [
                      BoxShadow(
                        color: step.color.withValues(alpha: 0.45),
                        blurRadius: 18,
                        spreadRadius: 2,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          Positioned(
            top: cardTop,
            left: (size.width - cardWidth) / 2,
            width: cardWidth,
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: (size.height - cardTop - 16)
                    .clamp(160.0, size.height - 16)
                    .toDouble(),
              ),
              child: SingleChildScrollView(
                child: TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0.92, end: 1),
                  duration: const Duration(milliseconds: 240),
                  curve: Curves.easeOutBack,
                  builder: (context, scale, child) {
                    return Transform.scale(scale: scale, child: child);
                  },
                  child: _CoachMarkCard(
                    step: step,
                    currentStep: currentStep,
                    totalSteps: totalSteps,
                    onNext: onNext,
                    onPrevious: onPrevious,
                    onSkip: onSkip,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CoachMarkCard extends StatelessWidget {
  final CoachMarkStep step;
  final int currentStep;
  final int totalSteps;
  final VoidCallback onNext;
  final VoidCallback? onPrevious;
  final VoidCallback onSkip;

  const _CoachMarkCard({
    required this.step,
    required this.currentStep,
    required this.totalSteps,
    required this.onNext,
    required this.onPrevious,
    required this.onSkip,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: step.color.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                backgroundColor: step.color.withValues(alpha: 0.14),
                child: Icon(step.icon, color: step.color),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  context.tr(step.title),
                  style: const TextStyle(
                    color: AppTheme.text,
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              Text(
                "$currentStep/$totalSteps",
                style: const TextStyle(
                  color: AppTheme.mutedText,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            context.tr(step.description),
            style: const TextStyle(
              color: AppTheme.mutedText,
              fontSize: 13,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 14),
          Wrap(
            alignment: WrapAlignment.end,
            spacing: 4,
            runSpacing: 4,
            children: [
              TextButton(onPressed: onSkip, child: Text(context.tr("Skip"))),
              if (onPrevious != null) ...[
                TextButton(
                  onPressed: onPrevious,
                  child: Text(context.tr("Back")),
                ),
              ],
              ElevatedButton(
                onPressed: onNext,
                style: ElevatedButton.styleFrom(
                  backgroundColor: step.color,
                  foregroundColor: Colors.white,
                ),
                child: Text(
                  currentStep == totalSteps
                      ? context.tr("Done")
                      : context.tr("Next"),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
