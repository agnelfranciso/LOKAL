import 'dart:ui';
import 'package:flutter/cupertino.dart';
import 'package:flutter/scheduler.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import 'models/app_prefs.dart';
import 'screens/home_games_screen.dart';
import 'screens/join_screen.dart';
import 'screens/onboarding_screen.dart';
import 'screens/settings_screen.dart';
import 'services/bug_report_service.dart';
import 'services/deep_link_service.dart';
import 'services/haptics_service.dart';
import 'services/lan_session.dart';
import 'services/release_update_service.dart';
import 'theme/lokal_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await DeepLinkService.instance.init();
  FlutterError.onError = (details) {
    FlutterError.presentError(details);
  };
  PlatformDispatcher.instance.onError = (error, stack) {
    return true;
  };
  ErrorWidget.builder = (details) => CupertinoPageScaffold(
        backgroundColor: const Color(0xFF0A0A0C),
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: const Color(0xFF161618),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: const Color(0xFF28282C)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(CupertinoIcons.exclamationmark_triangle_fill,
                      size: 34, color: LokalTheme.orange),
                  const SizedBox(height: 12),
                  const Text(
                    'Something went wrong',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: CupertinoColors.white,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    details.exceptionAsString(),
                    maxLines: 4,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: Color(0xFF98989F),
                    ),
                  ),
                  const SizedBox(height: 16),
                  CupertinoButton(
                    color: LokalTheme.blue,
                    borderRadius: BorderRadius.circular(14),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 18, vertical: 10),
                    onPressed: () async {
                      final metadata = await BugReportMetadata.collect();
                      final errorDetails = [
                        details.exceptionAsString(),
                        if (details.stack != null) details.stack.toString(),
                      ].join('\n\n');
                      final body = buildBugReportBody(
                        metadata: metadata,
                        appVariant: 'Full',
                        playMode: 'Not available from the error screen',
                        familySafe: 'Not available from the error screen',
                        defaultLanVisibility:
                            'Not available from the error screen',
                        game: 'Not available from the error screen',
                        whatHappened: details.exceptionAsString(),
                        steps: 'The app displayed its error screen. '
                            'The interaction that led to it was not captured.',
                        errorDetails: errorDetails,
                      );
                      final uri = buildBugReportUri(
                        title:
                            '[Crash / Error] LOKAL Full ${metadata.appVersion}',
                        body: body,
                      );
                      await launchUrl(
                        uri,
                        mode: LaunchMode.externalApplication,
                      );
                    },
                    child: const Text(
                      'Report Bug in Browser',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: CupertinoColors.white,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
  await LiquidGlassWidgets.initialize();
  final sp = await SharedPreferences.getInstance();
  final store = PrefsStore(sp);
  runApp(LokalApp(store: store));
}

class LokalApp extends StatefulWidget {
  final PrefsStore store;

  const LokalApp({super.key, required this.store});

  @override
  State<LokalApp> createState() => _LokalAppState();
}

class _LokalAppState extends State<LokalApp> {
  late UserPrefs _prefs;
  final LanSession _lanSession = LanSession();

  int _slowFrameStreak = 0;
  bool _pendingReduceMotion = false;

  @override
  void initState() {
    super.initState();
    _prefs = widget.store.load();
    HapticsService.enabled = _prefs.hapticsEnabled;
    SchedulerBinding.instance.addTimingsCallback(_onFrameTimings);
  }

  void _onFrameTimings(List<FrameTiming> timings) {
    if (!mounted || _prefs.reduceMotion || _pendingReduceMotion) return;
    for (final t in timings) {
      if (t.totalSpan.inMilliseconds > 28) {
        _slowFrameStreak++;
        if (_slowFrameStreak >= 4) {
          _slowFrameStreak = 0;
          _pendingReduceMotion = true;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            _pendingReduceMotion = false;
            if (!mounted || _prefs.reduceMotion) return;
            _updatePrefs(_prefs.copyWith(reduceMotion: true));
          });
          break;
        }
      } else {
        _slowFrameStreak = 0;
      }
    }
  }

  @override
  void dispose() {
    SchedulerBinding.instance.removeTimingsCallback(_onFrameTimings);
    _lanSession.leaveOrClose();
    _lanSession.dispose();
    super.dispose();
  }

  Future<void> _updatePrefs(UserPrefs next) async {
    if (!mounted) return;
    setState(() => _prefs = next);
    await widget.store.save(next);
  }

  @override
  Widget build(BuildContext context) {
    final brightness = _prefs.isDark ? Brightness.dark : Brightness.light;
    final scaffoldBg =
        _prefs.isDark ? const Color(0xFF000000) : const Color(0xFFF2F2F7);

    return CupertinoApp(
      title: 'LOKAL',
      debugShowCheckedModeBanner: false,
      theme: CupertinoThemeData(
        brightness: brightness,
        primaryColor: LokalTheme.blue,
        scaffoldBackgroundColor: scaffoldBg,
        textTheme: const CupertinoTextThemeData(
          textStyle: TextStyle(fontFamily: 'Geist'),
        ),
      ),
      builder: (context, child) => LiquidGlassWidgets.wrap(
        child: child ?? const SizedBox.shrink(),
      ),
      home: _prefs.onboardingDone
          ? MainShell(
              prefs: _prefs,
              onUpdatePrefs: _updatePrefs,
              lanSession: _lanSession,
            )
          : OnboardingScreen(
              prefs: _prefs,
              onComplete: _updatePrefs,
            ),
    );
  }
}

class MainShell extends StatefulWidget {
  final UserPrefs prefs;
  final ValueChanged<UserPrefs> onUpdatePrefs;
  final LanSession lanSession;

  const MainShell({
    super.key,
    required this.prefs,
    required this.onUpdatePrefs,
    required this.lanSession,
  });

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _tabIndex = 0;

  @override
  void initState() {
    super.initState();
    DeepLinkService.instance.pendingRoomCode.addListener(_onPendingRoom);
    if (DeepLinkService.instance.pendingRoomCode.value != null) {
      _tabIndex = 1;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) => _checkForUpdates());
  }

  void _onPendingRoom() {
    if (!mounted) return;
    if (DeepLinkService.instance.pendingRoomCode.value != null &&
        _tabIndex != 1) {
      setState(() => _tabIndex = 1);
    }
  }

  @override
  void dispose() {
    DeepLinkService.instance.pendingRoomCode.removeListener(_onPendingRoom);
    super.dispose();
  }

  Future<void> _checkForUpdates() async {
    final update = await ReleaseUpdateService.checkForUpdate();
    if (!mounted || update == null) return;
    await showCupertinoDialog<void>(
      context: context,
      builder: (dialogContext) => CupertinoAlertDialog(
        title: const Text('LOKAL update available'),
        content: Text('Version ${update.version} is ready to download.'),
        actions: [
          CupertinoDialogAction(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Later'),
          ),
          CupertinoDialogAction(
            isDefaultAction: true,
            onPressed: () async {
              Navigator.of(dialogContext).pop();
              await launchUrl(
                update.url,
                mode: LaunchMode.externalApplication,
              );
            },
            child: const Text('View release'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    const titles = ['LOKAL', 'Join LAN', 'Settings'];

    return GlassScaffold(
      appBar: GlassAppBar(
        title: Text(titles[_tabIndex]),
        actions: widget.prefs.showDevFpsBanner
            ? [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: (widget.prefs.reduceMotion
                            ? LokalTheme.orange
                            : LokalTheme.green)
                        .withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: Text(
                    widget.prefs.reduceMotion ? 'LITE-FX' : '60+ FPS',
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      color: widget.prefs.reduceMotion
                          ? LokalTheme.orange
                          : LokalTheme.green,
                    ),
                  ),
                ),
              ]
            : const [],
      ),
      bottomBar: GlassTabBar.bottom(
        selectedIndex: _tabIndex,
        onTabSelected: (idx) => setState(() => _tabIndex = idx),
        tabs: const [
          GlassTab(
            icon: Icon(CupertinoIcons.game_controller),
            activeIcon: Icon(CupertinoIcons.game_controller_solid),
            label: 'Games',
          ),
          GlassTab(
            icon: Icon(CupertinoIcons.wifi),
            activeIcon: Icon(CupertinoIcons.wifi),
            label: 'Join',
          ),
          GlassTab(
            icon: Icon(CupertinoIcons.gear),
            activeIcon: Icon(CupertinoIcons.gear_solid),
            label: 'Settings',
          ),
        ],
      ),
      body: IndexedStack(
        index: _tabIndex,
        children: [
          HomeGamesScreen(
            prefs: widget.prefs,
            onUpdatePrefs: widget.onUpdatePrefs,
            lanSession: widget.lanSession,
          ),
          JoinScreen(
            prefs: widget.prefs,
            onUpdatePrefs: widget.onUpdatePrefs,
            lanSession: widget.lanSession,
          ),
          SettingsScreen(
            prefs: widget.prefs,
            onUpdatePrefs: widget.onUpdatePrefs,
            lanSession: widget.lanSession,
          ),
        ],
      ),
    );
  }
}
