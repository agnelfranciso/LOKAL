import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokal_lite/models/app_prefs.dart';
import 'package:lokal_lite/screens/home_games_screen.dart';
import 'package:lokal_lite/screens/join_screen.dart';
import 'package:lokal_lite/screens/settings_screen.dart';
import 'package:lokal_lite/services/lan_session.dart';
import 'package:lokal_lite/widgets/lite_glass_compat.dart';

void main() {
  testWidgets('game cards render on tablet-sized screens', (tester) async {
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    tester.view.devicePixelRatio = 2;

    for (final size in [
      const Size(360, 800),
      const Size(800, 1200),
      const Size(1200, 800),
    ]) {
      final prefs = const UserPrefs();
      final lanSession = LanSession();
      tester.view.physicalSize = size * tester.view.devicePixelRatio;
      await tester.pumpWidget(
        CupertinoApp(
          home: GlassScaffold(
            appBar: const GlassAppBar(title: Text('LOKAL Lite')),
            bottomBar: GlassTabBar.bottom(
              selectedIndex: 0,
              onTabSelected: (_) {},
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
              index: 0,
              children: [
                HomeGamesScreen(
                  prefs: prefs,
                  onUpdatePrefs: (_) {},
                  lanSession: lanSession,
                ),
                JoinScreen(
                  prefs: prefs,
                  onUpdatePrefs: (_) {},
                  lanSession: lanSession,
                ),
                SettingsScreen(
                  prefs: prefs,
                  onUpdatePrefs: (_) {},
                  lanSession: lanSession,
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.text('Impostor'), findsOneWidget);
      expect(tester.takeException(), isNull);
    }
  });
}
