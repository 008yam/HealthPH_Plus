import 'package:flutter/material.dart';
import 'package:healthphplus/main_page.dart';
import '../localization/app_translations.dart';
import '../models/mobile_alert.dart';
import '../services/api_config.dart';
import '../services/mobile_alert_service.dart';
import '../services/profile_store.dart';
import '../theme/responsive.dart';
import '../theme/app_theme.dart';
import '../login_page.dart';
import '../widgets/animated_state_view.dart';
import '../widgets/disease_watch/disease_watch_header.dart';
import '../widgets/disease_watch/alert_details_dialog.dart';
import '../widgets/disease_watch/disease_watch_content.dart';
import '../widgets/coach_mark.dart';

class DiseaseWatchPage extends StatefulWidget {
  final MobileAlertService? alertService;
  const DiseaseWatchPage({super.key, this.alertService});
  @override
  State<DiseaseWatchPage> createState() => _DiseaseWatchPageState();
}

class _DiseaseWatchPageState extends State<DiseaseWatchPage> {
  late final MobileAlertService _service;
  final List<MobileAlert> _alerts = [];
  String? _cursor;
  String? _error;
  bool _authenticationRequired = false;
  bool _loading = false;
  bool _opening = false;
  int _generation = 0;
  final diseaseHeaderKey = GlobalKey();
  final diseaseSearchKey = GlobalKey();
  final diseaseFilterKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    _service =
        widget.alertService ?? MobileAlertService(baseUrl: ApiConfig.baseUrl);
    ProfileStore.instance.addListener(_profileChanged);
    _load();
    if (widget.alertService == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        Future.delayed(const Duration(milliseconds: 700), () {
          if (!mounted) return;
          CoachMark.showOnce(
            context,
            discoveryKey: 'disease_watch_v1',
            steps: [
              CoachMarkStep(
                targetKey: diseaseHeaderKey,
                title: 'Disease Watch',
                description:
                    'Review published health alerts. Use Refresh to request the latest available alerts.',
                icon: Icons.health_and_safety_outlined,
                color: AppTheme.primary,
              ),
              CoachMarkStep(
                targetKey: diseaseSearchKey,
                title: 'Search Alerts',
                description:
                    'Search alert titles, regions, and published guidance.',
                icon: Icons.search,
                color: AppTheme.info,
              ),
              CoachMarkStep(
                targetKey: diseaseFilterKey,
                title: 'Alert Status',
                description:
                    'Show all alerts, unread alerts, or alerts you have already opened.',
                icon: Icons.filter_list,
                color: AppTheme.warning,
              ),
            ],
          );
        });
      });
    }
  }

  void _profileChanged() => _load();

  Future<void> _refresh() async {
    _service.invalidateAlerts(
      accessToken: ProfileStore.instance.profile?.accessToken,
    );
    await _load();
  }

  Future<void> _load({bool more = false}) async {
    if (more && (_loading || _cursor == null)) return;
    final generation = ++_generation;
    setState(() {
      _authenticationRequired = false;
      _loading = true;
      _error = null;
      if (!more) {
        _alerts.clear();
        _cursor = null;
      }
    });
    try {
      final page = await _service.fetchAlerts(
        accessToken: ProfileStore.instance.profile?.accessToken,
        cursor: more ? _cursor : null,
      );
      if (!mounted || generation != _generation) return;
      setState(() {
        final ids = _alerts.map((a) => a.id).toSet();
        _alerts.addAll(page.items.where((a) => ids.add(a.id)));
        _cursor = page.nextCursor?.isNotEmpty == true ? page.nextCursor : null;
      });
    } catch (error) {
      if (!mounted || generation != _generation) return;

      final authenticationRequired =
          error is MobileAlertAuthenticationException;

      setState(() {
        _authenticationRequired = authenticationRequired;
        _error = authenticationRequired
            ? error.message
            : 'Unable to load alerts.';

        if (authenticationRequired) {
          _alerts.clear();
          _cursor = null;
        }
      });
    } finally {
      if (mounted && generation == _generation) {
        setState(() => _loading = false);
      }
    }
  }

  Future<void> _open(MobileAlert alert) async {
    if (_opening) return;
    setState(() => _opening = true);
    final token = ProfileStore.instance.profile?.accessToken;
    try {
      final detail = await _service.fetchAlert(
        alertId: alert.id,
        accessToken: token,
      );
      if (!mounted || token != ProfileStore.instance.profile?.accessToken) {
        return;
      }
      setState(() => _opening = false);
      await showDiseaseAlertDetailsDialog(context: context, alert: detail);
      if (!mounted || token != ProfileStore.instance.profile?.accessToken) {
        return;
      }
      try {
        final read = await _service.markAlertRead(
          alertId: alert.id,
          accessToken: token,
        );
        if (!mounted || token != ProfileStore.instance.profile?.accessToken) {
          return;
        }
        setState(() {
          final index = _alerts.indexWhere((a) => a.id == alert.id);
          if (index >= 0) _alerts[index] = read.item;
        });
      } catch (error) {
        if (!mounted) return;
        _notify(
          error is MobileAlertAuthenticationException
              ? error.message
              : 'Unable to mark alert as read.',
        );
      }
    } catch (error) {
      if (!mounted) return;
      _notify(
        error is MobileAlertAuthenticationException
            ? error.message
            : 'Unable to open this alert right now.',
      );
    } finally {
      if (mounted) setState(() => _opening = false);
    }
  }

  void _notify(String message) => ScaffoldMessenger.of(
    context,
  ).showSnackBar(SnackBar(content: Text(context.tr(message))));

  @override
  void dispose() {
    ProfileStore.instance.removeListener(_profileChanged);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pagePadding = Responsive.pagePadding(context);
    final contentMargin = Responsive.isLandscapePhone(context)
        ? EdgeInsets.fromLTRB(pagePadding, 8, pagePadding, 8)
        : EdgeInsets.all(pagePadding * 0.8);

    return Theme(
      data: AppTheme.lightTheme,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: Column(
          children: [
            KeyedSubtree(
              key: diseaseHeaderKey,
              child: DiseaseWatchHeader(
                loading: _loading,
                onBack: () {
                  if (Navigator.canPop(context)) {
                    Navigator.pop(context);
                  } else {
                    Navigator.pushReplacement(
                      context,
                      MaterialPageRoute(builder: (_) => const MainPage()),
                    );
                  }
                },
                onRefresh: _refresh,
              ),
            ),
            Expanded(
              child: Container(
                margin: contentMargin,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  border: Border.all(color: AppTheme.border),
                  borderRadius: AppTheme.cardRadius,
                ),
                child: _authenticationRequired
                    ? AnimatedStateView(
                        animation: StateAnimationKind.login,
                        title: context.tr(
                          'Sign in with a registered account to view alerts.',
                        ),
                        actionLabel: context.tr('Login'),
                        onAction: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const LoginPage(),
                            ),
                          );
                        },
                      )
                    : DiseaseWatchContent(
                        alerts: _alerts,
                        loading: _loading,
                        opening: _opening,
                        error: _error,
                        hasMore: _cursor != null,
                        onRefresh: _refresh,
                        onRetry: () => _load(more: _alerts.isNotEmpty),
                        onLoadMore: () => _load(more: true),
                        onOpen: _open,
                        searchKey: diseaseSearchKey,
                        filterKey: diseaseFilterKey,
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
