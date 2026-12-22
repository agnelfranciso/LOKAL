import 'dart:ui';
import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'models/app_prefs.dart';
import 'screens/home_games_screen.dart';
import 'screens/join_screen.dart';
import 'screens/settings_screen.dart';
import 'services/deep_link_service.dart';
import 'services/haptics_service.dart';
import 'services/lan_session.dart';
import 'services/release_update_service.dart';
import 'theme/lokal_theme.dart';
import 'widgets/lite_glass_compat.dart';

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
            child: Text(
              'Something went wrong: ${details.exceptionAsString()}',
              textAlign: TextAlign.center,
              style:
                  const TextStyle(color: CupertinoColors.white, fontSize: 14),
            ),
          ),
        ),
      );
  final sp = await SharedPreferences.getInstance();
  final store = PrefsStore(sp);
  runApp(LokalLiteApp(store: store));
}

class LokalLiteApp extends StatefulWidget {
  final PrefsStore store;

  const LokalLiteApp({super.key, required this.store});

  @override
  State<LokalLiteApp> createState() => _LokalLiteAppState();
}

class _LokalLiteAppState extends State<LokalLiteApp> {
  late UserPrefs _prefs;
  final LanSession _lanSession = LanSession();

  @override
  void initState() {
    super.initState();
    _prefs = widget.store.load().copyWith(
          reduceMotion: true,
          onboardingDone: true,
        );
    HapticsService.enabled = _prefs.hapticsEnabled;
  }

  @override
  void dispose() {
    _lanSession.leaveOrClose();
    _lanSession.dispose();
    super.dispose();
  }

  Future<void> _updatePrefs(UserPrefs next) async {
    HapticsService.enabled = next.hapticsEnabled;
    setState(() => _prefs = next);
    await widget.store.save(next);
  }

  @override
  Widget build(BuildContext context) {
    final brightness = _prefs.isDark ? Brightness.dark : Brightness.light;
    final scaffoldBg =
        _prefs.isDark ? const Color(0xFF000000) : const Color(0xFFF2F2F7);

    return CupertinoApp(
      title: 'LOKAL Lite',
      debugShowCheckedModeBanner: false,
      theme: CupertinoThemeData(
        brightness: brightness,
        primaryColor: LokalTheme.blue,
        scaffoldBackgroundColor: scaffoldBg,
      ),
      home: MainShell(
        prefs: _prefs,
        onUpdatePrefs: _updatePrefs,
        lanSession: _lanSession,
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
        title: const Text('LOKAL Lite update available'),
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
              await Clipboard.setData(
                  ClipboardData(text: update.url.toString()));
              if (mounted) {
                showCupertinoDialog<void>(
                  context: context,
                  builder: (context) => CupertinoAlertDialog(
                    content: const Text('Release link copied to clipboard.'),
                    actions: [
                      CupertinoDialogAction(
                        onPressed: () => Navigator.of(context).pop(),
                        child: const Text('OK'),
                      ),
                    ],
                  ),
                );
              }
            },
            child: const Text('Copy release link'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    const titles = ['LOKAL Lite', 'Join LAN', 'Settings'];

    return GlassScaffold(
      appBar: GlassAppBar(
        title: Text(titles[_tabIndex]),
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
