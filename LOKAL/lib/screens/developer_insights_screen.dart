import 'dart:io';

import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../data/prompts_budget.dart';
import '../data/prompts_classics.dart';
import '../data/prompts_couples.dart';
import '../data/prompts_deduction.dart';
import '../data/prompts_party.dart';
import '../models/app_prefs.dart';
import '../models/game_catalog.dart';
import '../services/lan_protocol.dart';
import '../services/lan_session.dart';
import '../theme/lokal_theme.dart';
import '../widgets/lokal_widgets.dart';

class DeveloperInsightsScreen extends StatefulWidget {
  final UserPrefs prefs;
  final LanSession? lanSession;

  const DeveloperInsightsScreen({
    super.key,
    required this.prefs,
    this.lanSession,
  });

  @override
  State<DeveloperInsightsScreen> createState() =>
      _DeveloperInsightsScreenState();
}

class _DeveloperInsightsScreenState extends State<DeveloperInsightsScreen> {
  late final Future<PackageInfo> _packageInfo = PackageInfo.fromPlatform();
  late final Future<BaseDeviceInfo> _deviceInfo = DeviceInfoPlugin().deviceInfo;
  late List<_DiagnosticCheck> _checks;
  DateTime _lastCheck = DateTime.now();

  UserPrefs get prefs => widget.prefs;

  @override
  void initState() {
    super.initState();
    _checks = _runChecks();
  }

  List<MapEntry<String, int>> get _promptPools => [
        MapEntry('Impostor word pairs', DeductionData.impostorPairs.length),
        MapEntry('Spy locations', DeductionData.spyLocations.length),
        MapEntry('Fake It prompts', DeductionData.fakeItPrompts.length),
        MapEntry('Fact Impostor pairs', DeductionData.factPairs.length),
        MapEntry('Hot Bomb categories', PartyData.hotBombCategories.length),
        MapEntry('Letterburg letters', PartyData.letterburgLetters.length),
        MapEntry('Truth prompts',
            PartyData.truthsFamily.length + PartyData.truthsSpicy.length),
        MapEntry('Dare prompts',
            PartyData.daresFamily.length + PartyData.daresSpicy.length),
        MapEntry(
            'Never Have I Ever prompts',
            PartyData.neverHaveIEverFamily.length +
                PartyData.neverHaveIEverSpicy.length),
        MapEntry('Most Likely prompts', PartyData.mostLikely.length),
        MapEntry('Would You Rather prompts', PartyData.wouldYouRather.length),
        MapEntry(
            'Share or Shot prompts',
            PartyData.shareOrShotFamily.length +
                PartyData.shareOrShotSpicy.length),
        MapEntry('Touchdown categories', PartyData.touchdownCategories.length),
        MapEntry(
            'Tilt It cards',
            ClassicsData.tiltDecks.values
                .fold<int>(0, (total, deck) => total + deck.length)),
        MapEntry('Who Am I cards', ClassicsData.whoAmI.length),
        MapEntry(
            'Qupid prompts',
            CouplesData.qupidDecks.values
                .fold<int>(0, (total, deck) => total + deck.length)),
        MapEntry('Questions for Love', CouplesData.questionsForLove.length),
        MapEntry('A or B prompts',
            CouplesData.aOrB.length + CouplesData.tormentOfChoice.length),
        MapEntry('Discussion starters', CouplesData.discussionStarters.length),
        MapEntry(
            r'$20 Challenge items',
            BudgetData.themes
                .fold<int>(0, (total, theme) => total + theme.items.length)),
        MapEntry('Secret Suitcase items', BudgetData.suitcaseItems.length),
      ];

  int get _customWordCount => prefs.customWordLists.values
      .fold<int>(0, (total, words) => total + words.length);

  int get _emptyCustomWordCount => prefs.customWordLists.values
      .expand((words) => words)
      .where((word) => word.trim().isEmpty)
      .length;

  List<_DiagnosticCheck> _runChecks() {
    final games = GameCatalog.all;
    final ids = games.map((game) => game.id).toSet();
    final promptCount =
        _promptPools.fold<int>(0, (total, pool) => total + pool.value);
    final prefsValid = prefs.defaultTimerSeconds > 0 &&
        prefs.defaultRounds > 0 &&
        prefs.deviceId.trim().isNotEmpty;
    final customWordsValid = _emptyCustomWordCount == 0;

    return [
      _DiagnosticCheck('Game IDs are unique', ids.length == games.length),
      _DiagnosticCheck(
        'Player limits are valid',
        games.every((game) =>
            game.minPlayers >= 1 && game.minPlayers <= game.maxPlayers),
      ),
      _DiagnosticCheck('Built-in prompt pools are populated', promptCount > 0),
      _DiagnosticCheck('LAN room-code formats validate', _lanCodeChecksPass()),
      _DiagnosticCheck('Local preferences are initialized', prefsValid),
      _DiagnosticCheck(
        'Custom word lists contain no blank entries',
        customWordsValid,
        detail: customWordsValid
            ? null
            : '$_emptyCustomWordCount blank entries found',
      ),
    ];
  }

  bool _lanCodeChecksPass() =>
      LanProtocol.isValidRoomCode(
          LanProtocol.generateRoomCode(isPublic: true)) &&
      LanProtocol.isValidRoomCode(
          LanProtocol.generateRoomCode(isPublic: false));

  void _rerunChecks() {
    setState(() {
      _checks = _runChecks();
      _lastCheck = DateTime.now();
    });
  }

  Future<void> _copyReport() async {
    try {
      final package = await _packageInfo;
      final device = await _deviceInfo;
      final media = MediaQuery.of(context);
      await Clipboard.setData(
        ClipboardData(text: _report(package, device, media)),
      );
      if (mounted) {
        GlassToast.show(context, message: 'Developer report copied.');
      }
    } on PlatformException catch (error) {
      if (mounted) {
        GlassToast.show(
          context,
          message:
              'Could not collect diagnostics: ${error.message ?? error.code}',
        );
      }
    }
  }

  String _report(
    PackageInfo package,
    BaseDeviceInfo device,
    MediaQueryData media,
  ) {
    final checks = _checks
        .map((check) =>
            '${check.passed ? "PASS" : "FAIL"}: ${check.title}${check.detail == null ? "" : " (${check.detail})"}')
        .join('\n');
    final lan = widget.lanSession;
    return [
      'LOKAL Developer Diagnostics',
      'App: ${package.appName} ${package.version}+${package.buildNumber}',
      'Package: ${package.packageName}',
      'Build mode: ${_buildMode()}',
      'Platform: ${defaultTargetPlatform.name}',
      'Device: ${_deviceSummary(device)}',
      'OS: ${_osSummary(device)}',
      'Display: ${media.size.width.toStringAsFixed(0)}x${media.size.height.toStringAsFixed(0)} logical px at ${media.devicePixelRatio.toStringAsFixed(2)}x',
      'Locale: ${Platform.localeName}',
      'Games: ${GameCatalog.all.length} across ${GameCategory.values.length} categories',
      'Prompt entries: ${_promptPools.fold<int>(0, (total, pool) => total + pool.value)}',
      'Custom lists/entries: ${prefs.customWordLists.length}/$_customWordCount',
      'Saved player profiles: ${prefs.playerLists.length}',
      'Favorites: ${prefs.favoriteGameIds.length}',
      'LAN: ${_lanSummary(lan)}',
      'Checks (updated ${_lastCheck.toIso8601String()}):',
      checks,
      'Privacy: device IDs, room codes, IP addresses, player names, and prompt text are omitted.',
    ].join('\n');
  }

  String _buildMode() {
    if (kReleaseMode) return 'Release';
    if (kProfileMode) return 'Profile';
    return 'Debug';
  }

  String _deviceSummary(BaseDeviceInfo info) {
    if (info is AndroidDeviceInfo) {
      return '${info.manufacturer} ${info.model}'.trim();
    }
    if (info is IosDeviceInfo) return info.model;
    if (info is WindowsDeviceInfo) return info.productName;
    if (info is MacOsDeviceInfo) return info.model;
    if (info is LinuxDeviceInfo) return info.prettyName;
    return 'Unavailable';
  }

  String _osSummary(BaseDeviceInfo info) {
    if (info is AndroidDeviceInfo) {
      return 'Android ${info.version.release} (API ${info.version.sdkInt})';
    }
    if (info is IosDeviceInfo) {
      return '${info.systemName} ${info.systemVersion}';
    }
    if (info is WindowsDeviceInfo) {
      return 'Windows ${info.majorVersion}.${info.minorVersion} '
          '(build ${info.buildNumber})';
    }
    if (info is MacOsDeviceInfo) return 'macOS ${info.osRelease}';
    if (info is LinuxDeviceInfo) return '${info.prettyName} ${info.version}';
    return '${Platform.operatingSystem} ${Platform.operatingSystemVersion}';
  }

  String _lanSummary(LanSession? session) {
    if (session == null) return 'session context unavailable';
    if (!session.isActive) return 'inactive';
    return [
      session.isHost ? 'host' : 'client',
      session.inGame ? 'in game' : 'in lobby',
      session.gameTitle.isEmpty ? 'game unknown' : session.gameTitle,
      '${session.players.length} players',
      session.isPublic ? 'public room' : 'private room',
    ].join(', ');
  }

  List<MapEntry<String, String>> _deviceRows(BaseDeviceInfo info) {
    final rows = <MapEntry<String, String>>[
      MapEntry('Model', _deviceSummary(info)),
      MapEntry('Operating system', _osSummary(info)),
    ];
    if (info is AndroidDeviceInfo) {
      rows
        ..add(MapEntry('Brand', info.brand))
        ..add(MapEntry('Physical device', info.isPhysicalDevice.toString()))
        ..add(MapEntry('Supported ABIs', info.supportedAbis.join(', ')));
    } else if (info is IosDeviceInfo) {
      rows.add(MapEntry('Physical device', info.isPhysicalDevice.toString()));
    } else if (info is WindowsDeviceInfo) {
      rows
        ..add(MapEntry('CPU cores', info.numberOfCores.toString()))
        ..add(MapEntry('System memory', '${info.systemMemoryInMegabytes} MB'));
    } else if (info is MacOsDeviceInfo) {
      rows
        ..add(MapEntry('Active CPUs', info.activeCPUs.toString()))
        ..add(MapEntry('System memory', '${info.memorySize} bytes'));
    }
    return rows;
  }

  @override
  Widget build(BuildContext context) {
    final primary = LokalTheme.primaryText(context);
    final secondary = LokalTheme.secondaryText(context);
    final media = MediaQuery.of(context);
    final categoryCounts = {
      for (final category in GameCategory.values)
        category.title:
            GameCatalog.all.where((game) => game.category == category).length,
    };

    return CupertinoPageScaffold(
      backgroundColor: LokalTheme.bg(context),
      navigationBar: CupertinoNavigationBar(
        middle: Text('Developer Insights',
            style: TextStyle(color: primary, fontSize: 17)),
        leading: CupertinoNavigationBarBackButton(
          color: primary,
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        backgroundColor: LokalTheme.bg(context).withValues(alpha: 0.92),
      ),
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: [
            _section(
              'BUILD & APP',
              [
                FutureBuilder<PackageInfo>(
                  future: _packageInfo,
                  builder: (context, snapshot) {
                    if (snapshot.hasError) {
                      return _metric(
                          'App metadata', 'Unavailable: ${snapshot.error}');
                    }
                    if (!snapshot.hasData) {
                      return _metric('App metadata', 'Loading…');
                    }
                    final info = snapshot.data!;
                    return Column(
                      children: [
                        _metric('Application', info.appName),
                        _metric('Package ID', info.packageName),
                        _metric('Version / build',
                            '${info.version} (${info.buildNumber})'),
                      ],
                    );
                  },
                ),
                _metric('Build mode', _buildMode()),
                _metric('Target platform', defaultTargetPlatform.name),
                _metric('LAN discovery / WebSocket ports',
                    '${LanProtocol.discoveryPort} / ${LanProtocol.defaultWsPort}'),
              ],
            ),
            _section(
              'DEVICE & DISPLAY',
              [
                FutureBuilder<BaseDeviceInfo>(
                  future: _deviceInfo,
                  builder: (context, snapshot) {
                    if (snapshot.hasError) {
                      return _metric(
                          'Device metadata', 'Unavailable: ${snapshot.error}');
                    }
                    if (!snapshot.hasData) {
                      return _metric('Device metadata', 'Loading…');
                    }
                    return Column(
                      children: [
                        for (final row in _deviceRows(snapshot.data!))
                          _metric(row.key, row.value),
                      ],
                    );
                  },
                ),
                _metric(
                    'Logical display',
                    '${media.size.width.toStringAsFixed(0)} × '
                        '${media.size.height.toStringAsFixed(0)}'),
                _metric('Pixel density',
                    '${media.devicePixelRatio.toStringAsFixed(2)}×'),
                _metric('Text scale',
                    '${(media.textScaler.scale(14) / 14 * 100).round()}%'),
                _metric(
                    'Locale', Localizations.localeOf(context).toLanguageTag()),
                _metric('Platform brightness', media.platformBrightness.name),
              ],
            ),
            _section(
              'LIVE LAN SESSION',
              [
                _metric('Status', _lanSummary(widget.lanSession)),
                _metric(
                    'Connection role',
                    widget.lanSession == null || !widget.lanSession!.isActive
                        ? 'None'
                        : widget.lanSession!.role.name),
                _metric(
                    'Connected players',
                    widget.lanSession?.isActive == true
                        ? '${widget.lanSession!.players.length}'
                        : '—'),
                _metric('Room code, IP address, and player names',
                    'Hidden from diagnostics'),
              ],
            ),
            _section(
              'APP CONFIGURATION',
              [
                _metric('Default LAN visibility',
                    prefs.defaultLanPublic ? 'Public' : 'Private'),
                _metric('Family-safe mode', prefs.familySafe ? 'On' : 'Off'),
                _metric('Default timer / rounds',
                    '${prefs.defaultTimerSeconds}s / ${prefs.defaultRounds}'),
                _metric(
                    'Skip / auto-advance',
                    '${prefs.allowSkips ? "On" : "Off"} / '
                        '${prefs.autoAdvanceTurns ? "On" : "Off"}'),
                _metric(
                    'Haptics / sound',
                    '${prefs.hapticsEnabled ? "On" : "Off"} / '
                        '${prefs.soundEffects ? "On" : "Off"}'),
                _metric(
                    'Reduce motion / large text',
                    '${prefs.reduceMotion ? "On" : "Off"} / '
                        '${prefs.largeCardText ? "On" : "Off"}'),
                _metric('Custom word lists / entries',
                    '${prefs.customWordLists.length} / $_customWordCount'),
                _metric('Player groups / saved profiles',
                    '${prefs.playerLists.length} / ${prefs.savedPlayers.length}'),
                _metric(
                    'Favorite games / saved Qupid prompts',
                    '${prefs.favoriteGameIds.length} / '
                        '${prefs.savedQupidPrompts.length}'),
              ],
            ),
            _section(
              'GAME CATALOG',
              [
                _metric('Registered games', '${GameCatalog.all.length}'),
                _metric(
                    'Play modes',
                    'Pass & Play ${GameCatalog.all.where((g) => g.mode.supportsPassAndPlay).length} · '
                        'LAN ${GameCatalog.all.where((g) => g.mode.supportsLan).length}'),
                for (final entry in categoryCounts.entries)
                  _metric(entry.key, '${entry.value} games'),
              ],
            ),
            _section(
              'BUILT-IN CONTENT POOLS',
              [
                _metric('Total prompt and item entries',
                    '${_promptPools.fold<int>(0, (total, pool) => total + pool.value)}'),
                for (final pool in _promptPools)
                  _metric(pool.key, '${pool.value}'),
              ],
            ),
            _section(
              'SELF-CHECKS',
              [
                for (final check in _checks)
                  _metric(
                    check.title,
                    check.detail ?? (check.passed ? 'PASS' : 'NEEDS ATTENTION'),
                    valueColor:
                        check.passed ? LokalTheme.green : LokalTheme.orange,
                  ),
                _metric('Last run', _lastCheck.toLocal().toString()),
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      Expanded(
                        child: CupertinoButton.filled(
                          onPressed: _rerunChecks,
                          child: const Text('Run Self-Check'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: CupertinoButton(
                          color: LokalTheme.blue,
                          onPressed: _copyReport,
                          child: const Text('Copy Report'),
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                  child: Text(
                    'The copied report omits device IDs, room codes, network addresses, player names, and prompt text.',
                    style: TextStyle(fontSize: 12, color: secondary),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _section(String title, List<Widget> children) {
    final secondary = LokalTheme.secondaryText(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 4, bottom: 8),
            child: Text(
              title,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.7,
                color: secondary,
              ),
            ),
          ),
          GlassGroupedSection(
            surfaceStyle: GlassSurfaceStyle.solid,
            margin: EdgeInsets.zero,
            children: children,
          ),
        ],
      ),
    );
  }

  Widget _metric(String label, String value, {Color? valueColor}) {
    final primary = LokalTheme.primaryText(context);
    final secondary = LokalTheme.secondaryText(context);
    return GlassListTile(
      title: Text(label,
          style: TextStyle(
              fontSize: 13, fontWeight: FontWeight.w600, color: primary)),
      subtitle: Text(value,
          style: TextStyle(fontSize: 12, color: valueColor ?? secondary)),
    );
  }
}

class _DiagnosticCheck {
  final String title;
  final bool passed;
  final String? detail;

  const _DiagnosticCheck(this.title, this.passed, {this.detail});
}
