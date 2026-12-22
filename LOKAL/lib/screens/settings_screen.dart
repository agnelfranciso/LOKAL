import 'dart:convert';
import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/app_prefs.dart';
import '../models/game_catalog.dart';
import '../models/player.dart';
import '../services/bug_report_service.dart';
import '../services/lan_session.dart';
import '../services/release_update_service.dart';
import '../theme/lokal_theme.dart';
import '../widgets/lokal_widgets.dart';
import 'developer_insights_screen.dart';

class SettingsScreen extends StatefulWidget {
  final UserPrefs prefs;
  final ValueChanged<UserPrefs> onUpdatePrefs;
  final LanSession? lanSession;

  const SettingsScreen({
    super.key,
    required this.prefs,
    required this.onUpdatePrefs,
    this.lanSession,
  });

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  int _lokalTapCount = 0;

  UserPrefs get prefs => widget.prefs;
  ValueChanged<UserPrefs> get onUpdatePrefs => widget.onUpdatePrefs;

  void _onTapLokal() {
    if (prefs.devOptionsUnlocked) return;
    _lokalTapCount++;
    if (_lokalTapCount >= 7) {
      _lokalTapCount = 0;
      onUpdatePrefs(prefs.copyWith(devOptionsUnlocked: true));
      showGlassConfirmationDialog(
        context: context,
        title: 'Developer Options Unlocked',
        message:
            'You are now a developer! Customize word lists & prompts for games and sync them to LAN players when hosting.',
        showCancelButton: false,
        actions: [
          GlassConfirmationDialogAction(
            label: 'Nice!',
            isPrimary: true,
            onPressed: () {},
          ),
        ],
      );
    } else {
      final remaining = 7 - _lokalTapCount;
      if (remaining <= 5) {
        GlassToast.show(
          context,
          message:
              'You are $remaining ${remaining == 1 ? "step" : "steps"} away from being a developer.',
        );
      }
    }
  }

  void _openBugReportSheet(BuildContext context) {
    final descCtrl = TextEditingController();
    final gameCtrl = TextEditingController();
    final playModeCtrl = TextEditingController();
    final stepsCtrl = TextEditingController();
    var categoryIdx = 0;
    const cats = ['Crash / Error', 'LAN / Hotspot', 'Game / UI', 'Other'];

    GlassModalSheet.show(
      context: context,
      surfaceStyle: GlassSurfaceStyle.solid,
      initialState: GlassSheetState.half,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (sheetCtx, setSheet) {
            final primary = LokalTheme.primaryText(sheetCtx);
            final secondary = LokalTheme.secondaryText(sheetCtx);
            final chip = LokalTheme.chip(sheetCtx);

            return InheritedGlassSurfaceStyle(
              surfaceStyle: GlassSurfaceStyle.solid,
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 32),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Report a Bug on GitHub',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w700,
                              color: primary,
                            ),
                          ),
                        ),
                        GlassIconButton(
                          icon: const Icon(CupertinoIcons.xmark, size: 17),
                          onPressed: () => Navigator.of(sheetCtx).pop(),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Generates a pre-filled GitHub Issue link with your OS & settings.',
                      style: TextStyle(fontSize: 13, color: secondary),
                    ),
                    const SizedBox(height: 14),
                    GlassSegmentedControl(
                      segments: [
                        for (final c in cats)
                          GlassSegment(label: c.split(' ').first),
                      ],
                      selectedIndex: categoryIdx,
                      onSegmentSelected: (i) => setSheet(() => categoryIdx = i),
                    ),
                    const SizedBox(height: 14),
                    CupertinoTextField(
                      controller: gameCtrl,
                      placeholder: 'Game involved (optional)',
                      placeholderStyle: TextStyle(color: secondary),
                      style: TextStyle(color: primary, fontSize: 14),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: chip,
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    const SizedBox(height: 10),
                    CupertinoTextField(
                      controller: playModeCtrl,
                      placeholder:
                          'Play mode (Pass & Play / LAN Public / LAN Private)',
                      placeholderStyle: TextStyle(color: secondary),
                      style: TextStyle(color: primary, fontSize: 14),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: chip,
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    const SizedBox(height: 10),
                    CupertinoTextField(
                      controller: descCtrl,
                      maxLines: 4,
                      placeholder: 'What happened? (optional)',
                      placeholderStyle: TextStyle(color: secondary),
                      style: TextStyle(color: primary, fontSize: 14),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: chip,
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    const SizedBox(height: 10),
                    CupertinoTextField(
                      controller: stepsCtrl,
                      maxLines: 3,
                      placeholder: 'Steps to reproduce (optional)',
                      placeholderStyle: TextStyle(color: secondary),
                      style: TextStyle(color: primary, fontSize: 14),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: chip,
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Device model, OS, app version, and these details will be '
                      'prefilled in an editable GitHub draft. No device IDs or '
                      'serial numbers are included.',
                      style: TextStyle(fontSize: 12, color: secondary),
                    ),
                    const SizedBox(height: 12),
                    GlassButton.custom(
                      onTap: () async {
                        final metadata = await BugReportMetadata.collect();
                        final game = gameCtrl.text.trim();
                        final title = '[${cats[categoryIdx]}] '
                            '${game.isEmpty ? 'LOKAL mobile report' : game}';
                        final body = buildBugReportBody(
                          metadata: metadata,
                          appVariant: 'Full',
                          playMode: playModeCtrl.text,
                          familySafe: prefs.familySafe ? 'Enabled' : 'Disabled',
                          defaultLanVisibility:
                              prefs.defaultLanPublic ? 'Public' : 'Private',
                          game: game,
                          whatHappened: descCtrl.text,
                          steps: stepsCtrl.text,
                          errorDetails: '',
                        );
                        final uri = buildBugReportUri(title: title, body: body);
                        if (!sheetCtx.mounted) return;
                        Navigator.of(sheetCtx).pop();
                        final opened = await launchUrl(
                          uri,
                          mode: LaunchMode.externalApplication,
                        );
                        if (opened || !context.mounted) return;
                        await Clipboard.setData(ClipboardData(text: body));
                        if (!context.mounted) return;
                        GlassToast.show(
                          context,
                          message:
                              'Could not open browser. Report details copied to clipboard.',
                        );
                      },
                      width: double.infinity,
                      height: 50,
                      shape: LokalTheme.btnShape,
                      style: GlassButtonStyle.prominent,
                      tintColor: LokalTheme.blue,
                      child: const Text(
                        'Continue to GitHub with Details',
                        style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: CupertinoColors.white),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _openCustomWordlistsSheet(
    BuildContext context,
    UserPrefs currentPrefs,
    ValueChanged<UserPrefs> updatePrefs,
  ) {
    const editableGames = [
      ('impostor', 'Impostor (Word or Word|Hint)'),
      ('spy', 'Spy (Locations)'),
      ('who_am_i', 'Who Am I? (Identities)'),
      ('charades', 'Charades (Words)'),
      ('wrong_answers_only', 'Wrong Answers Only'),
      ('hot_bomb', 'Hot Bomb (Categories)'),
      ('dont_say_same', 'Don’t Say The Same'),
      ('chosen_one', 'The Chosen One'),
      ('who_wrote_that', 'Who Wrote That'),
      ('truth_or_dare', 'Truth or Dare'),
      ('never_have_i_ever', 'Never Have I Ever'),
      ('most_likely', "Who's Most Likely"),
      ('share_or_shot', 'Share or Shot'),
      ('questions_for_love', 'Questions for Love'),
      ('discussion_starter', 'Discussion Starter'),
    ];
    int tab = 0; // 0: Manual Editor, 1: JSON Editor
    String selectedId = editableGames.first.$1;
    final itemCtrl = TextEditingController();
    var working = Map<String, List<String>>.from(
      currentPrefs.customWordLists
          .map((k, v) => MapEntry(k, List<String>.from(v))),
    );
    String encodeWorking() => working.isEmpty
        ? ''
        : const JsonEncoder.withIndent('  ').convert({'games': working});
    final jsonCtrl = TextEditingController(text: encodeWorking());
    String? errorMsg;

    GlassModalSheet.show(
      context: context,
      surfaceStyle: GlassSurfaceStyle.solid,
      initialState: GlassSheetState.half,
      builder: (ctx) => StatefulBuilder(
        builder: (sheetCtx, setSheet) {
          final primary = LokalTheme.primaryText(sheetCtx);
          final secondary = LokalTheme.secondaryText(sheetCtx);
          final chip = LokalTheme.chip(sheetCtx);
          final items = working[selectedId] ?? const <String>[];

          void saveWorking({bool syncJson = true}) {
            working.removeWhere((_, v) => v.isEmpty);
            if (syncJson) {
              jsonCtrl.text = encodeWorking();
            }
            updatePrefs(currentPrefs.copyWith(customWordLists: working));
          }

          bool applyJson({bool showToast = true}) {
            final raw = jsonCtrl.text.trim();
            if (raw.isEmpty) {
              working = {};
              errorMsg = null;
              saveWorking(syncJson: false);
              if (showToast) {
                GlassToast.show(sheetCtx, message: 'Custom wordlists cleared.');
              }
              return true;
            }
            try {
              final decoded = jsonDecode(raw);
              if (decoded is! Map || decoded['games'] is! Map) {
                setSheet(() => errorMsg =
                    'Invalid format. Expected {"games": {"impostor": [...]}}.');
                return false;
              }
              working = (decoded['games'] as Map).map(
                (k, v) => MapEntry(
                  k.toString(),
                  (v as List?)?.map((e) => e.toString()).toList() ??
                      const <String>[],
                ),
              );
              errorMsg = null;
              saveWorking(syncJson: false);
              if (showToast) {
                GlassToast.show(
                  sheetCtx,
                  message:
                      'Saved custom lists for ${working.length} games!',
                );
              }
              return true;
            } catch (e) {
              setSheet(() => errorMsg = 'Invalid JSON: $e');
              return false;
            }
          }

          return InheritedGlassSurfaceStyle(
            surfaceStyle: GlassSurfaceStyle.solid,
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 32),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Import Custom Wordlists',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                            color: primary,
                          ),
                        ),
                      ),
                      GlassIconButton(
                        icon: const Icon(CupertinoIcons.xmark, size: 17),
                        onPressed: () => Navigator.of(sheetCtx).pop(),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Add words manually or edit Master JSON — both stay synced. On LAN, only the Host needs custom words.',
                    style: TextStyle(fontSize: 13, color: secondary),
                  ),
                  const SizedBox(height: 12),
                  GlassSegmentedControl(
                    segments: const [
                      GlassSegment(label: 'Manual Editor'),
                      GlassSegment(label: 'JSON Editor'),
                    ],
                    selectedIndex: tab,
                    onSegmentSelected: (next) {
                      if (tab == 1 && next == 0 && jsonCtrl.text.trim().isNotEmpty) {
                        if (!applyJson(showToast: false)) return;
                      } else if (next == 1) {
                        jsonCtrl.text = encodeWorking();
                        errorMsg = null;
                      }
                      setSheet(() => tab = next);
                    },
                  ),
                  const SizedBox(height: 14),
                  if (tab == 0) ...[
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          for (final entry in editableGames)
                            Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: GestureDetector(
                                onTap: () =>
                                    setSheet(() => selectedId = entry.$1),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 12, vertical: 7),
                                  decoration: BoxDecoration(
                                    color: selectedId == entry.$1
                                        ? LokalTheme.blue
                                        : chip,
                                    borderRadius: BorderRadius.circular(99),
                                  ),
                                  child: Text(
                                    '${entry.$2.split(' (').first} (${working[entry.$1]?.length ?? 0})',
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w600,
                                      color: selectedId == entry.$1
                                          ? CupertinoColors.white
                                          : primary,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: CupertinoTextField(
                            controller: itemCtrl,
                            placeholder: selectedId == 'impostor'
                                ? 'Add Word or Word|Hint…'
                                : 'Add custom word or prompt…',
                            style: TextStyle(color: primary),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 11),
                            decoration: BoxDecoration(
                              color: chip,
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        GlassButton.custom(
                          onTap: () {
                            final text = itemCtrl.text.trim();
                            if (text.isEmpty) return;
                            setSheet(() {
                              working[selectedId] = [
                                text,
                                ...(working[selectedId] ?? const []),
                              ];
                              itemCtrl.clear();
                              saveWorking();
                            });
                          },
                          width: 72,
                          height: 40,
                          shape: LokalTheme.btnShape,
                          style: GlassButtonStyle.prominent,
                          tintColor: LokalTheme.blue,
                          child: const Text(
                            'Add',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: CupertinoColors.white,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    if (items.isEmpty)
                      Text(
                        'No custom entries for this game yet.',
                        style: TextStyle(fontSize: 13, color: secondary),
                      )
                    else
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (var i = 0; i < items.length; i++)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 6),
                              decoration: BoxDecoration(
                                color: chip,
                                borderRadius: BorderRadius.circular(99),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    items[i],
                                    style: TextStyle(
                                        fontSize: 13, color: primary),
                                  ),
                                  const SizedBox(width: 6),
                                  GestureDetector(
                                    onTap: () {
                                      setSheet(() {
                                        final next = List<String>.from(items)
                                          ..removeAt(i);
                                        working[selectedId] = next;
                                        saveWorking();
                                      });
                                    },
                                    child: Icon(
                                      CupertinoIcons.xmark_circle_fill,
                                      size: 16,
                                      color: secondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                  ] else ...[
                    GlassButton.custom(
                      onTap: () async {
                        final uri = Uri.parse(
                          'https://lokal-party.vercel.app/custom',
                        );
                        await launchUrl(
                          uri,
                          mode: LaunchMode.externalApplication,
                        );
                      },
                      width: double.infinity,
                      height: 42,
                      shape: LokalTheme.btnShape,
                      style: GlassButtonStyle.filled,
                      tintColor: LokalTheme.blue,
                      child: const Text(
                        'How to do it (Custom Packs Guide)',
                        style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: LokalTheme.blue),
                      ),
                    ),
                    const SizedBox(height: 12),
                    CupertinoTextField(
                      controller: jsonCtrl,
                      maxLines: 8,
                      placeholder: '{"version": 1, "games": {...}}',
                      placeholderStyle: TextStyle(color: secondary),
                      style: TextStyle(
                        color: primary,
                        fontSize: 13,
                        fontFamily: 'Geist',
                      ),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: chip,
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    if (errorMsg != null) ...[
                      const SizedBox(height: 8),
                      Text(errorMsg!,
                          style: const TextStyle(
                              fontSize: 12.5, color: LokalTheme.red)),
                    ],
                    const SizedBox(height: 12),
                    GlassButton.custom(
                      onTap: () => setSheet(() => applyJson()),
                      width: double.infinity,
                      height: 50,
                      shape: LokalTheme.btnShape,
                      style: GlassButtonStyle.prominent,
                      tintColor: LokalTheme.blue,
                      child: const Text(
                        'Apply & Save JSON',
                        style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: CupertinoColors.white),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  void _editProfile(BuildContext context) {
    final ctrl = TextEditingController(text: prefs.playerName);
    var colorIdx = prefs.avatarColorIndex;

    GlassModalSheet.show(
      context: context,
      surfaceStyle: GlassSurfaceStyle.solid,
      initialState: GlassSheetState.half,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (sheetCtx, setSheet) {
            final primary = LokalTheme.primaryText(sheetCtx);
            final chip = LokalTheme.chip(sheetCtx);
            return InheritedGlassSurfaceStyle(
              surfaceStyle: GlassSurfaceStyle.solid,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Player Profile',
                      style: TextStyle(
                        fontSize: 21,
                        fontWeight: FontWeight.w700,
                        color: primary,
                      ),
                    ),
                    const SizedBox(height: 16),
                    CupertinoTextField(
                      controller: ctrl,
                      placeholder: 'Your nickname',
                      style: TextStyle(color: primary, fontSize: 16),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 13),
                      decoration: BoxDecoration(
                        color: chip,
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: [
                        for (var i = 0; i < LokalTheme.avatarColors.length; i++)
                          GestureDetector(
                            onTap: () => setSheet(() => colorIdx = i),
                            child: Container(
                              width: 32,
                              height: 32,
                              decoration: BoxDecoration(
                                color: LokalTheme.avatarColors[i],
                                shape: BoxShape.circle,
                                border: i == colorIdx
                                    ? Border.all(
                                        color: primary,
                                        width: 2.5,
                                      )
                                    : null,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 22),
                    GlassButton.custom(
                      onTap: () {
                        final name = ctrl.text.trim().isEmpty
                            ? 'Player'
                            : ctrl.text.trim();
                        onUpdatePrefs(prefs.copyWith(
                          playerName: name,
                          avatarColorIndex: colorIdx,
                        ));
                        Navigator.of(sheetCtx).pop();
                      },
                      width: double.infinity,
                      height: 50,
                      shape: LokalTheme.btnShape,
                      style: GlassButtonStyle.prominent,
                      tintColor: LokalTheme.blue,
                      child: const Text(
                        'Save Profile',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: CupertinoColors.white,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _managePlayerList(BuildContext context) {
    final listNameCtrl = TextEditingController();
    final playerNameCtrl = TextEditingController();
    var lists = List<PlayerListGroup>.from(prefs.playerLists);
    String? editingListId;

    GlassModalSheet.show(
      context: context,
      surfaceStyle: GlassSurfaceStyle.solid,
      initialState: GlassSheetState.half,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (sheetCtx, setSheet) {
            final primary = LokalTheme.primaryText(sheetCtx);
            final secondary = LokalTheme.secondaryText(sheetCtx);
            final chip = LokalTheme.chip(sheetCtx);

            void saveLists(List<PlayerListGroup> next) {
              setSheet(() => lists = next);
              onUpdatePrefs(prefs.copyWith(playerLists: next));
            }

            void createList() {
              final title = listNameCtrl.text.trim();
              if (title.isEmpty) return;
              final newGroup = PlayerListGroup(
                id: 'pl_${DateTime.now().microsecondsSinceEpoch}',
                name: title,
                players: const [],
              );
              listNameCtrl.clear();
              saveLists([...lists, newGroup]);
              setSheet(() => editingListId = newGroup.id);
            }

            final activeGroup = editingListId == null
                ? null
                : lists.where((g) => g.id == editingListId).firstOrNull;

            if (activeGroup != null) {
              void addPlayerToGroup() {
                final pname = playerNameCtrl.text.trim();
                if (pname.isEmpty) return;
                if (!activeGroup.players
                    .any((n) => n.toLowerCase() == pname.toLowerCase())) {
                  final updated = activeGroup.copyWith(
                    players: [...activeGroup.players, pname],
                  );
                  saveLists(lists
                      .map((g) => g.id == activeGroup.id ? updated : g)
                      .toList());
                }
                playerNameCtrl.clear();
              }

              return InheritedGlassSurfaceStyle(
                surfaceStyle: GlassSurfaceStyle.solid,
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 14, 20, 32),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          GlassIconButton(
                            icon: const Icon(CupertinoIcons.chevron_left,
                                size: 17),
                            onPressed: () =>
                                setSheet(() => editingListId = null),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              activeGroup.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w700,
                                color: primary,
                              ),
                            ),
                          ),
                          GlassIconButton(
                            icon: const Icon(CupertinoIcons.xmark, size: 17),
                            onPressed: () => Navigator.of(sheetCtx).pop(),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(
                            child: CupertinoTextField(
                              controller: playerNameCtrl,
                              placeholder: 'Add player name…',
                              placeholderStyle: TextStyle(color: secondary),
                              style: TextStyle(color: primary, fontSize: 15),
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 11),
                              decoration: BoxDecoration(
                                color: chip,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              onSubmitted: (_) => addPlayerToGroup(),
                            ),
                          ),
                          const SizedBox(width: 10),
                          GlassButton.custom(
                            onTap: addPlayerToGroup,
                            width: 72,
                            height: 42,
                            shape: LokalTheme.btnShape,
                            style: GlassButtonStyle.prominent,
                            tintColor: LokalTheme.blue,
                            child: const Text(
                              'Add',
                              style: TextStyle(
                                  fontWeight: FontWeight.w600,
                                  color: CupertinoColors.white),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      if (activeGroup.players.isEmpty)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          child: Center(
                            child: Text(
                              'No players in "${activeGroup.name}" yet.',
                              style: TextStyle(fontSize: 14, color: secondary),
                            ),
                          ),
                        )
                      else
                        GlassGroupedSection(
                          surfaceStyle: GlassSurfaceStyle.solid,
                          margin: EdgeInsets.zero,
                          children: [
                            for (var i = 0; i < activeGroup.players.length; i++)
                              GlassListTile(
                                leading: PlayerAvatar(
                                  player: Player(
                                    id: 'saved_${activeGroup.id}_$i',
                                    name: activeGroup.players[i],
                                    colorIndex: i + 1,
                                  ),
                                  size: 34,
                                ),
                                title: Text(activeGroup.players[i],
                                    style: TextStyle(
                                        fontWeight: FontWeight.w600,
                                        color: primary)),
                                trailing: CupertinoButton(
                                  padding: EdgeInsets.zero,
                                  minimumSize: const Size(28, 28),
                                  onPressed: () {
                                    final nextPlayers =
                                        List<String>.from(activeGroup.players)
                                          ..removeAt(i);
                                    final updated = activeGroup.copyWith(
                                        players: nextPlayers);
                                    saveLists(lists
                                        .map((g) => g.id == activeGroup.id
                                            ? updated
                                            : g)
                                        .toList());
                                  },
                                  child: const Icon(
                                    CupertinoIcons.minus_circle_fill,
                                    size: 20,
                                    color: LokalTheme.red,
                                  ),
                                ),
                              ),
                          ],
                        ),
                    ],
                  ),
                ),
              );
            }

            return InheritedGlassSurfaceStyle(
              surfaceStyle: GlassSurfaceStyle.solid,
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 32),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Manage Player Lists',
                            style: TextStyle(
                              fontSize: 21,
                              fontWeight: FontWeight.w700,
                              color: primary,
                            ),
                          ),
                        ),
                        GlassIconButton(
                          icon: const Icon(CupertinoIcons.xmark, size: 17),
                          onPressed: () => Navigator.of(sheetCtx).pop(),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Create named groups (e.g. "College Squad" or "Family") and add players inside each list.',
                      style: TextStyle(fontSize: 13, color: secondary),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: CupertinoTextField(
                            controller: listNameCtrl,
                            placeholder: 'New list name…',
                            placeholderStyle: TextStyle(color: secondary),
                            style: TextStyle(color: primary, fontSize: 15),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 11),
                            decoration: BoxDecoration(
                              color: chip,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            onSubmitted: (_) => createList(),
                          ),
                        ),
                        const SizedBox(width: 10),
                        GlassButton.custom(
                          onTap: createList,
                          width: 82,
                          height: 42,
                          shape: LokalTheme.btnShape,
                          style: GlassButtonStyle.prominent,
                          tintColor: LokalTheme.blue,
                          child: const Text(
                            'Create',
                            style: TextStyle(
                                fontWeight: FontWeight.w600,
                                color: CupertinoColors.white),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    if (lists.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        child: Center(
                          child: Text(
                            'No player lists created yet.',
                            style: TextStyle(fontSize: 14, color: secondary),
                          ),
                        ),
                      )
                    else
                      GlassGroupedSection(
                        surfaceStyle: GlassSurfaceStyle.solid,
                        margin: EdgeInsets.zero,
                        children: [
                          for (var i = 0; i < lists.length; i++)
                            GlassListTile(
                              onTap: () =>
                                  setSheet(() => editingListId = lists[i].id),
                              leading: const Icon(CupertinoIcons.person_2_fill,
                                  size: 18, color: LokalTheme.blue),
                              title: Text(lists[i].name,
                                  style: TextStyle(
                                      fontWeight: FontWeight.w600,
                                      color: primary)),
                              subtitle: Text(
                                lists[i].players.isEmpty
                                    ? 'Empty · Tap to add players'
                                    : '${lists[i].players.length} players · ${lists[i].players.join(", ")}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style:
                                    TextStyle(fontSize: 12, color: secondary),
                              ),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  CupertinoButton(
                                    padding: EdgeInsets.zero,
                                    minimumSize: const Size(28, 28),
                                    onPressed: () {
                                      final next =
                                          List<PlayerListGroup>.from(lists)
                                            ..removeAt(i);
                                      saveLists(next);
                                    },
                                    child: const Icon(
                                      CupertinoIcons.trash,
                                      size: 17,
                                      color: LokalTheme.red,
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  Icon(CupertinoIcons.chevron_right,
                                      size: 15, color: secondary),
                                ],
                              ),
                            ),
                        ],
                      ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final primary = LokalTheme.primaryText(context);
    final secondary = LokalTheme.secondaryText(context);
    final topPad = MediaQuery.paddingOf(context).top + 60;
    final me = Player(
      id: prefs.deviceId,
      name: prefs.playerName,
      colorIndex: prefs.avatarColorIndex,
    );

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 760),
        child: CustomScrollView(
          physics: const BouncingScrollPhysics(
            parent: AlwaysScrollableScrollPhysics(),
          ),
          slivers: [
            SliverPadding(
              padding: EdgeInsets.fromLTRB(16, topPad, 16, 120),
              sliver: SliverList(
                delegate: SliverChildListDelegate([
                  _header('PLAYER PROFILE', secondary),
                  GlassGroupedSection(
                    surfaceStyle: GlassSurfaceStyle.solid,
                    margin: EdgeInsets.zero,
                    children: [
                      GlassListTile(
                        onTap: () => _editProfile(context),
                        leading: PlayerAvatar(player: me, size: 42),
                        title: Text(
                          prefs.playerName,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: primary,
                          ),
                        ),
                        subtitle: Text(
                          'Tap to change nickname & avatar color',
                          style: TextStyle(fontSize: 12.5, color: secondary),
                        ),
                        trailing: Icon(CupertinoIcons.chevron_right,
                            size: 15, color: secondary),
                      ),
                    ],
                  ),
                  const SizedBox(height: 22),
                  _header('PREFERENCES', secondary),
                  GlassGroupedSection(
                    surfaceStyle: GlassSurfaceStyle.solid,
                    margin: EdgeInsets.zero,
                    children: [
                      GlassListTile(
                        onTap: () => _pushSubPage(
                          context,
                          'Player Lists',
                          (ctx, p, update) => [
                            _switchTile(
                              icon: CupertinoIcons.person_3_fill,
                              iconColor: LokalTheme.blue,
                              title: 'Use Player List',
                              subtitle:
                                  'Ask to load your saved players in Pass & Play games',
                              value: p.usePlayerList,
                              primary: LokalTheme.primaryText(ctx),
                              secondary: LokalTheme.secondaryText(ctx),
                              onChanged: (v) =>
                                  update(p.copyWith(usePlayerList: v)),
                            ),
                            _switchTile(
                              icon: CupertinoIcons.shuffle,
                              iconColor: LokalTheme.purple,
                              title: 'Randomize List Order',
                              subtitle:
                                  'Shuffle player order when loading a list for fun turn orders',
                              value: p.randomizePlayerList,
                              primary: LokalTheme.primaryText(ctx),
                              secondary: LokalTheme.secondaryText(ctx),
                              onChanged: (v) =>
                                  update(p.copyWith(randomizePlayerList: v)),
                            ),
                            Opacity(
                              opacity: p.usePlayerList ? 1.0 : 0.42,
                              child: GlassListTile(
                                onTap: p.usePlayerList
                                    ? () => _managePlayerList(ctx)
                                    : null,
                                leading: Icon(
                                  CupertinoIcons.person_crop_circle_badge_plus,
                                  size: 18,
                                  color: p.usePlayerList
                                      ? LokalTheme.green
                                      : LokalTheme.secondaryText(ctx),
                                ),
                                title: Text('Manage Player Lists',
                                    style: TextStyle(
                                        color: LokalTheme.primaryText(ctx))),
                                subtitle: Text(
                                  !p.usePlayerList
                                      ? 'Turn on Use Player List to manage'
                                      : (p.playerLists.isEmpty
                                          ? 'No lists created yet'
                                          : '${p.playerLists.length} ${p.playerLists.length == 1 ? "list" : "lists"} created'),
                                  style: TextStyle(
                                      fontSize: 12,
                                      color: LokalTheme.secondaryText(ctx)),
                                ),
                                trailing: Icon(CupertinoIcons.chevron_right,
                                    size: 15,
                                    color: LokalTheme.secondaryText(ctx)),
                              ),
                            ),
                          ],
                        ),
                        leading: const Icon(CupertinoIcons.person_3_fill,
                            size: 18, color: LokalTheme.blue),
                        title: Text('Player Lists',
                            style: TextStyle(color: primary)),
                        subtitle: Text(
                          prefs.usePlayerList
                              ? '${prefs.playerLists.length} lists'
                              : 'Off',
                          style: TextStyle(fontSize: 12, color: secondary),
                        ),
                        trailing: Icon(CupertinoIcons.chevron_right,
                            size: 15, color: secondary),
                      ),
                      GlassListTile(
                        onTap: () => _pushSubPage(
                          context,
                          'Gameplay & Rules',
                          (ctx, p, update) => [
                            _switchTile(
                              icon: CupertinoIcons.shield_lefthalf_fill,
                              iconColor: LokalTheme.green,
                              title: 'Family Safe (Under 18)',
                              subtitle: 'Hides Date Night & adult prompts',
                              value: p.familySafe,
                              primary: LokalTheme.primaryText(ctx),
                              secondary: LokalTheme.secondaryText(ctx),
                              onChanged: (v) =>
                                  update(p.copyWith(familySafe: v)),
                            ),
                            _switchTile(
                              icon: CupertinoIcons.forward_fill,
                              iconColor: LokalTheme.teal,
                              title: 'Allow Prompt Skips',
                              subtitle:
                                  'Skip cards without penalty in party games',
                              value: p.allowSkips,
                              primary: LokalTheme.primaryText(ctx),
                              secondary: LokalTheme.secondaryText(ctx),
                              onChanged: (v) =>
                                  update(p.copyWith(allowSkips: v)),
                            ),
                            _switchTile(
                              icon: CupertinoIcons.arrow_right_circle_fill,
                              iconColor: LokalTheme.indigo,
                              title: 'Auto-Advance Turns',
                              value: p.autoAdvanceTurns,
                              primary: LokalTheme.primaryText(ctx),
                              secondary: LokalTheme.secondaryText(ctx),
                              onChanged: (v) =>
                                  update(p.copyWith(autoAdvanceTurns: v)),
                            ),
                            GlassListTile(
                              leading: const Icon(CupertinoIcons.repeat,
                                  size: 18, color: LokalTheme.purple),
                              title: Text('Default Rounds',
                                  style: TextStyle(
                                      color: LokalTheme.primaryText(ctx))),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  GlassStepper(
                                    value: p.defaultRounds.toDouble(),
                                    min: 3,
                                    max: 15,
                                    step: 1,
                                    onChanged: (v) => update(
                                        p.copyWith(defaultRounds: v.toInt())),
                                  ),
                                  const SizedBox(width: 8),
                                  Text('${p.defaultRounds}',
                                      style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                          color: LokalTheme.blue)),
                                ],
                              ),
                            ),
                          ],
                        ),
                        leading: const Icon(CupertinoIcons.slider_horizontal_3,
                            size: 18, color: LokalTheme.green),
                        title: Text('Gameplay & Rules',
                            style: TextStyle(color: primary)),
                        subtitle: Text(
                          '${prefs.defaultRounds} rounds · ${prefs.defaultTimerSeconds}s · ${prefs.familySafe ? "Family Safe" : "All Ages"}',
                          style: TextStyle(fontSize: 12, color: secondary),
                        ),
                        trailing: Icon(CupertinoIcons.chevron_right,
                            size: 15, color: secondary),
                      ),
                      GlassListTile(
                        onTap: () => _pushSubPage(
                          context,
                          'LAN & Networking',
                          (ctx, p, update) => [
                            _switchTile(
                              icon: CupertinoIcons.wifi,
                              iconColor: LokalTheme.blue,
                              title: 'Public LAN Rooms by Default',
                              subtitle: 'Off = Private room by default',
                              value: p.defaultLanPublic,
                              primary: LokalTheme.primaryText(ctx),
                              secondary: LokalTheme.secondaryText(ctx),
                              onChanged: (v) =>
                                  update(p.copyWith(defaultLanPublic: v)),
                            ),
                          ],
                        ),
                        leading: const Icon(CupertinoIcons.wifi,
                            size: 18, color: LokalTheme.teal),
                        title: Text('LAN & Networking',
                            style: TextStyle(color: primary)),
                        subtitle: Text(
                          prefs.defaultLanPublic
                              ? 'Default: Public'
                              : 'Default: Private',
                          style: TextStyle(fontSize: 12, color: secondary),
                        ),
                        trailing: Icon(CupertinoIcons.chevron_right,
                            size: 15, color: secondary),
                      ),
                      GlassListTile(
                        onTap: () => _pushSubPage(
                          context,
                          'Appearance & Feel',
                          (ctx, p, update) => [
                            _switchTile(
                              icon: CupertinoIcons.moon_fill,
                              iconColor: LokalTheme.indigo,
                              title: 'Dark Liquid Glass',
                              value: p.isDark,
                              primary: LokalTheme.primaryText(ctx),
                              secondary: LokalTheme.secondaryText(ctx),
                              onChanged: (v) => update(p.copyWith(isDark: v)),
                            ),
                            _switchTile(
                              icon: CupertinoIcons.hand_draw_fill,
                              iconColor: LokalTheme.orange,
                              title: 'Haptic Feedback',
                              value: p.hapticsEnabled,
                              primary: LokalTheme.primaryText(ctx),
                              secondary: LokalTheme.secondaryText(ctx),
                              onChanged: (v) =>
                                  update(p.copyWith(hapticsEnabled: v)),
                            ),
                            _switchTile(
                              icon: CupertinoIcons.speaker_2_fill,
                              iconColor: LokalTheme.pink,
                              title: 'Sound Effects',
                              value: p.soundEffects,
                              primary: LokalTheme.primaryText(ctx),
                              secondary: LokalTheme.secondaryText(ctx),
                              onChanged: (v) =>
                                  update(p.copyWith(soundEffects: v)),
                            ),
                            _switchTile(
                              icon: CupertinoIcons.textformat_size,
                              iconColor: LokalTheme.green,
                              title: 'Large Card Text',
                              value: p.largeCardText,
                              primary: LokalTheme.primaryText(ctx),
                              secondary: LokalTheme.secondaryText(ctx),
                              onChanged: (v) =>
                                  update(p.copyWith(largeCardText: v)),
                            ),
                            _switchTile(
                              icon: CupertinoIcons.sparkles,
                              iconColor: LokalTheme.blue,
                              title: 'Reduce Motion',
                              value: p.reduceMotion,
                              primary: LokalTheme.primaryText(ctx),
                              secondary: LokalTheme.secondaryText(ctx),
                              onChanged: (v) =>
                                  update(p.copyWith(reduceMotion: v)),
                            ),
                          ],
                        ),
                        leading: const Icon(CupertinoIcons.paintbrush_fill,
                            size: 18, color: LokalTheme.purple),
                        title: Text('Appearance & Feel',
                            style: TextStyle(color: primary)),
                        subtitle: Text(
                          '${prefs.isDark ? "Dark" : "Light"} · Haptics ${prefs.hapticsEnabled ? "On" : "Off"}',
                          style: TextStyle(fontSize: 12, color: secondary),
                        ),
                        trailing: Icon(CupertinoIcons.chevron_right,
                            size: 15, color: secondary),
                      ),
                    ],
                  ),
                  if (prefs.devOptionsUnlocked) ...[
                    const SizedBox(height: 22),
                    _header('DEVELOPER OPTIONS', secondary),
                    GlassGroupedSection(
                      surfaceStyle: GlassSurfaceStyle.solid,
                      margin: EdgeInsets.zero,
                      children: [
                        GlassListTile(
                          onTap: () => _pushSubPage(
                            context,
                            'Developer Options',
                            (ctx, p, update) => [
                              GlassListTile(
                                onTap: () =>
                                    Navigator.of(ctx, rootNavigator: true).push(
                                  CupertinoPageRoute<void>(
                                    builder: (_) => DeveloperInsightsScreen(
                                      prefs: p,
                                      lanSession: widget.lanSession,
                                    ),
                                  ),
                                ),
                                leading: const Icon(
                                  CupertinoIcons.chart_bar_alt_fill,
                                  size: 18,
                                  color: LokalTheme.blue,
                                ),
                                title: Text('Developer Insights',
                                    style: TextStyle(
                                        fontWeight: FontWeight.w600,
                                        color: LokalTheme.primaryText(ctx))),
                                subtitle: Text(
                                  'Build, device, game, LAN & self-check details',
                                  style: TextStyle(
                                      fontSize: 12,
                                      color: LokalTheme.secondaryText(ctx)),
                                ),
                                trailing: Icon(CupertinoIcons.chevron_right,
                                    size: 15,
                                    color: LokalTheme.secondaryText(ctx)),
                              ),
                              GlassListTile(
                                onTap: () =>
                                    _openCustomWordlistsSheet(ctx, p, update),
                                leading: const Icon(
                                    CupertinoIcons.doc_text_fill,
                                    size: 18,
                                    color: LokalTheme.orange),
                                title: Text('Import Custom Wordlists',
                                    style: TextStyle(
                                        fontWeight: FontWeight.w600,
                                        color: LokalTheme.primaryText(ctx))),
                                subtitle: Text(
                                  'Add manually or via Master JSON (synced)',
                                  style: TextStyle(
                                      fontSize: 12,
                                      color: LokalTheme.secondaryText(ctx)),
                                ),
                                trailing: Icon(CupertinoIcons.chevron_right,
                                    size: 15,
                                    color: LokalTheme.secondaryText(ctx)),
                              ),
                              _switchTile(
                                icon: CupertinoIcons.layers_alt_fill,
                                iconColor: LokalTheme.purple,
                                title: 'Replace Built-in Words',
                                subtitle:
                                    'Use only your custom pack when a game has custom words',
                                value: p.customWordsReplaceBuiltIn,
                                primary: LokalTheme.primaryText(ctx),
                                secondary: LokalTheme.secondaryText(ctx),
                                onChanged: (v) => update(
                                    p.copyWith(customWordsReplaceBuiltIn: v)),
                              ),
                              _switchTile(
                                icon: CupertinoIcons.speedometer,
                                iconColor: LokalTheme.teal,
                                title: 'Live FPS / Frame Pill',
                                subtitle:
                                    'Show live frame-time indicator in main shell',
                                value: p.showDevFpsBanner,
                                primary: LokalTheme.primaryText(ctx),
                                secondary: LokalTheme.secondaryText(ctx),
                                onChanged: (v) =>
                                    update(p.copyWith(showDevFpsBanner: v)),
                              ),
                              GlassListTile(
                                onTap: () {
                                  update(p.copyWith(onboardingDone: false));
                                  GlassToast.show(ctx,
                                      message: 'Onboarding reset.');
                                },
                                leading: const Icon(
                                    CupertinoIcons.arrow_counterclockwise,
                                    size: 18,
                                    color: LokalTheme.blue),
                                title: Text('Reset Onboarding',
                                    style: TextStyle(
                                        color: LokalTheme.primaryText(ctx))),
                              ),
                              GlassListTile(
                                onTap: () {
                                  update(p.copyWith(customWordLists: const {}));
                                  GlassToast.show(ctx,
                                      message:
                                          'Cleared all custom word lists.');
                                },
                                leading: const Icon(CupertinoIcons.trash,
                                    size: 18, color: LokalTheme.red),
                                title: const Text('Clear Custom Word Lists',
                                    style: TextStyle(color: LokalTheme.red)),
                              ),
                              GlassListTile(
                                onTap: () {
                                  update(p.copyWith(devOptionsUnlocked: false));
                                  Navigator.of(ctx).pop();
                                },
                                leading: const Icon(
                                    CupertinoIcons.eye_slash_fill,
                                    size: 18,
                                    color: LokalTheme.red),
                                title: const Text('Hide Developer Options',
                                    style: TextStyle(color: LokalTheme.red)),
                              ),
                            ],
                          ),
                          leading: const Icon(CupertinoIcons.wrench_fill,
                              size: 18, color: LokalTheme.orange),
                          title: Text('Developer Options',
                              style: TextStyle(
                                  fontWeight: FontWeight.w600, color: primary)),
                          subtitle: Text(
                            'Update word lists & LAN sync tools',
                            style: TextStyle(fontSize: 12, color: secondary),
                          ),
                          trailing: Icon(CupertinoIcons.chevron_right,
                              size: 15, color: secondary),
                        ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 22),
                  _header('ABOUT LOKAL', secondary),
                  GlassGroupedSection(
                    surfaceStyle: GlassSurfaceStyle.solid,
                    margin: EdgeInsets.zero,
                    children: [
                      GlassListTile(
                        onTap: _onTapLokal,
                        leading: ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: Image.asset(
                            'assets/images/lokal_logo.png',
                            width: 34,
                            height: 34,
                          ),
                        ),
                        title: Text('LOKAL',
                            style: TextStyle(
                                fontWeight: FontWeight.w700, color: primary)),
                        subtitle: Text('Offline Party & LAN Gamebox',
                            style: TextStyle(fontSize: 12, color: secondary)),
                        trailing: Text('${GameCatalog.all.length} Games',
                            style: TextStyle(color: secondary)),
                      ),
                      GlassListTile(
                        leading: Icon(CupertinoIcons.wifi_slash,
                            size: 18, color: secondary),
                        title: Text('Offline LAN Engine',
                            style: TextStyle(color: primary)),
                        trailing: Text('Wi-Fi / Hotspot',
                            style: TextStyle(color: secondary)),
                      ),
                      GlassListTile(
                        onTap: () => _openBugReportSheet(context),
                        leading: const Icon(CupertinoIcons.ant_fill,
                            size: 18, color: LokalTheme.orange),
                        title: Text('Report a Bug on GitHub',
                            style: TextStyle(color: primary)),
                        subtitle: Text(
                          'Pre-filled mobile issue link',
                          style: TextStyle(fontSize: 12, color: secondary),
                        ),
                        trailing: Icon(CupertinoIcons.chevron_right,
                            size: 15, color: secondary),
                      ),
                      GlassListTile(
                        onTap: () => _openUpdaterSheet(context),
                        leading: Icon(CupertinoIcons.tag_fill,
                            size: 18, color: LokalTheme.blue),
                        title:
                            Text('Version', style: TextStyle(color: primary)),
                        subtitle: Text(
                          'Tap to check for updates',
                          style: TextStyle(fontSize: 12, color: secondary),
                        ),
                        trailing: Text('1.1.0',
                            style: TextStyle(color: secondary)),
                      ),
                    ],
                  ),
                ]),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _openUpdaterSheet(BuildContext context) {
    Future<UpdateCheckResult> checkFuture =
        ReleaseUpdateService.checkManually();
    bool downloading = false;
    double progress = 0;
    int receivedBytes = 0;
    int totalBytes = 0;
    String? downloadedApkPath;
    bool needsInstallPerm = false;
    String? downloadError;

    String fmtMb(int bytes) =>
        '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';

    GlassModalSheet.show(
      context: context,
      surfaceStyle: GlassSurfaceStyle.solid,
      initialState: GlassSheetState.half,
      builder: (ctx) => StatefulBuilder(
        builder: (sheetCtx, setSheet) {
          final primary = LokalTheme.primaryText(sheetCtx);
          final secondary = LokalTheme.secondaryText(sheetCtx);
          final card = LokalTheme.cardElevated(sheetCtx);
          final border = LokalTheme.border(sheetCtx);

          return InheritedGlassSurfaceStyle(
            surfaceStyle: GlassSurfaceStyle.solid,
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
              child: FutureBuilder<UpdateCheckResult>(
                future: checkFuture,
                builder: (_, snap) {
                  final waiting =
                      snap.connectionState != ConnectionState.done;
                  final result = snap.data;
                  final hasUpdate = !waiting &&
                      result?.status == UpdateCheckStatus.updateAvailable &&
                      result?.update != null;
                  final update = result?.update;

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 38,
                            height: 38,
                            decoration: BoxDecoration(
                              color: (hasUpdate
                                      ? LokalTheme.green
                                      : LokalTheme.blue)
                                  .withValues(alpha: 0.16),
                              borderRadius: BorderRadius.circular(11),
                            ),
                            child: Icon(
                              hasUpdate
                                  ? CupertinoIcons.arrow_down_circle_fill
                                  : CupertinoIcons.checkmark_shield_fill,
                              size: 20,
                              color: hasUpdate
                                  ? LokalTheme.green
                                  : LokalTheme.blue,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'LOKAL Updater',
                                  style: TextStyle(
                                    fontSize: 19,
                                    fontWeight: FontWeight.w700,
                                    color: primary,
                                  ),
                                ),
                                Text(
                                  waiting
                                      ? 'Checking GitHub Releases…'
                                      : hasUpdate
                                          ? 'New release ready to install'
                                          : 'Automatic self-update',
                                  style: TextStyle(
                                      fontSize: 12.5, color: secondary),
                                ),
                              ],
                            ),
                          ),
                          GlassIconButton(
                            icon: const Icon(CupertinoIcons.xmark, size: 17),
                            onPressed: () => Navigator.of(sheetCtx).pop(),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: card,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: border),
                        ),
                        child: waiting
                            ? Row(
                                children: [
                                  const CupertinoActivityIndicator(),
                                  const SizedBox(width: 12),
                                  Text(
                                    'Checking GitHub Releases…',
                                    style: TextStyle(
                                        fontSize: 15, color: primary),
                                  ),
                                ],
                              )
                            : result == null ||
                                    result.status == UpdateCheckStatus.error
                                ? Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const Text(
                                        'Could not check for updates',
                                        style: TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w700,
                                          color: LokalTheme.orange,
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        result?.error ??
                                            'Please check your internet connection.',
                                        style: TextStyle(
                                            fontSize: 13.5, color: secondary),
                                      ),
                                    ],
                                  )
                                : hasUpdate && update != null
                                    ? Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            children: [
                                              Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                        horizontal: 10,
                                                        vertical: 4),
                                                decoration: BoxDecoration(
                                                  color: LokalTheme.green
                                                      .withValues(alpha: 0.16),
                                                  borderRadius:
                                                      BorderRadius.circular(99),
                                                ),
                                                child: Text(
                                                  'v${result!.currentVersion} → ${update.version}',
                                                  style: const TextStyle(
                                                    fontSize: 12.5,
                                                    fontWeight: FontWeight.w700,
                                                    color: LokalTheme.green,
                                                  ),
                                                ),
                                              ),
                                              const Spacer(),
                                              if (update.apkSizeBytes > 0)
                                                Text(
                                                  '${update.abiLabel} · ${fmtMb(update.apkSizeBytes)}',
                                                  style: TextStyle(
                                                    fontSize: 12,
                                                    fontWeight: FontWeight.w600,
                                                    color: secondary,
                                                  ),
                                                ),
                                            ],
                                          ),
                                          if (update.notes.isNotEmpty) ...[
                                            const SizedBox(height: 12),
                                            ConstrainedBox(
                                              constraints: const BoxConstraints(
                                                  maxHeight: 150),
                                              child: SingleChildScrollView(
                                                child: Text(
                                                  ReleaseUpdateService
                                                      .cleanChangelog(
                                                          update.notes),
                                                  style: TextStyle(
                                                    fontSize: 13,
                                                    height: 1.45,
                                                    color: primary,
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ],
                                        ],
                                      )
                                    : Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          const Text(
                                            'LOKAL is up to date',
                                            style: TextStyle(
                                              fontSize: 17,
                                              fontWeight: FontWeight.w700,
                                              color: LokalTheme.green,
                                            ),
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            'Installed version: v${result!.currentVersion}',
                                            style: TextStyle(
                                                fontSize: 13,
                                                color: secondary),
                                          ),
                                        ],
                                      ),
                      ),
                      if (downloading || downloadedApkPath != null) ...[
                        const SizedBox(height: 14),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: card,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: border),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    downloading
                                        ? 'Downloading APK…'
                                        : needsInstallPerm
                                            ? 'Permission needed in Settings'
                                            : 'Download ready',
                                    style: TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w600,
                                      color: needsInstallPerm
                                          ? LokalTheme.orange
                                          : primary,
                                    ),
                                  ),
                                  Text(
                                    totalBytes > 0
                                        ? '${(progress * 100).round()}% · ${fmtMb(receivedBytes)} / ${fmtMb(totalBytes)}'
                                        : '${(progress * 100).round()}%',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: secondary,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(99),
                                child: SizedBox(
                                  height: 7,
                                  child: Stack(
                                    children: [
                                      Container(
                                        color: secondary.withValues(alpha: 0.2),
                                      ),
                                      FractionallySizedBox(
                                        widthFactor:
                                            downloading ? progress : 1.0,
                                        child: Container(
                                          color: needsInstallPerm
                                              ? LokalTheme.orange
                                              : LokalTheme.green,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              if (needsInstallPerm) ...[
                                const SizedBox(height: 8),
                                Text(
                                  'Enable "Allow from this source" in Android Settings, then tap Install APK below.',
                                  style: TextStyle(
                                      fontSize: 12, color: secondary),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                      if (downloadError != null) ...[
                        const SizedBox(height: 10),
                        Text(
                          downloadError!,
                          style: const TextStyle(
                              fontSize: 12.5, color: LokalTheme.red),
                        ),
                      ],
                      const SizedBox(height: 16),
                      if (hasUpdate && update != null) ...[
                        GlassButton.custom(
                          onTap: downloading
                              ? () {}
                              : () async {
                                  if (downloadedApkPath != null) {
                                    final st = await ReleaseUpdateService
                                        .installLocalApk(downloadedApkPath!);
                                    if (!sheetCtx.mounted) return;
                                    setSheet(() {
                                      needsInstallPerm =
                                          st == 'permission_required';
                                    });
                                    return;
                                  }
                                  if (update.apkUrl == null) {
                                    await launchUrl(update.url,
                                        mode: LaunchMode.externalApplication);
                                    return;
                                  }
                                  setSheet(() {
                                    downloading = true;
                                    progress = 0;
                                    downloadError = null;
                                    needsInstallPerm = false;
                                  });
                                  try {
                                    final dl = await ReleaseUpdateService
                                        .downloadAndInstallUpdate(
                                      update,
                                      onProgress: (pct, rec, tot) {
                                        if (!sheetCtx.mounted) return;
                                        setSheet(() {
                                          progress = pct;
                                          receivedBytes = rec;
                                          totalBytes = tot;
                                        });
                                      },
                                    );
                                    if (!sheetCtx.mounted) return;
                                    setSheet(() {
                                      downloading = false;
                                      downloadedApkPath = dl.filePath;
                                      needsInstallPerm =
                                          dl.status == 'permission_required';
                                    });
                                  } catch (e) {
                                    if (!sheetCtx.mounted) return;
                                    setSheet(() {
                                      downloading = false;
                                      downloadError = 'Download failed: $e';
                                    });
                                  }
                                },
                          width: double.infinity,
                          height: 50,
                          shape: LokalTheme.btnShape,
                          style: GlassButtonStyle.prominent,
                          tintColor: needsInstallPerm
                              ? LokalTheme.orange
                              : LokalTheme.green,
                          child: Text(
                            downloading
                                ? 'Downloading ${(progress * 100).round()}%…'
                                : downloadedApkPath != null
                                    ? (needsInstallPerm
                                        ? 'Install Downloaded APK'
                                        : 'Open Android Installer')
                                    : 'Download & Install ${update.version}',
                            style: const TextStyle(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w600,
                              color: CupertinoColors.white,
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Center(
                          child: CupertinoButton(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 6),
                            onPressed: () => launchUrl(
                              update.url,
                              mode: LaunchMode.externalApplication,
                            ),
                            child: Text(
                              'View Release on GitHub',
                              style:
                                  TextStyle(fontSize: 13, color: secondary),
                            ),
                          ),
                        ),
                      ] else if (!waiting)
                        GlassButton.custom(
                          onTap: () {
                            setSheet(() {
                              checkFuture =
                                  ReleaseUpdateService.checkManually();
                            });
                          },
                          width: double.infinity,
                          height: 48,
                          shape: LokalTheme.btnShape,
                          style: GlassButtonStyle.filled,
                          tintColor: LokalTheme.blue,
                          child: const Text(
                            'Check Again',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: LokalTheme.blue,
                            ),
                          ),
                        ),
                    ],
                  );
                },
              ),
            ),
          );
        },
      ),
    );
  }

  void _pushSubPage(
    BuildContext context,
    String title,
    List<Widget> Function(
      BuildContext ctx,
      UserPrefs current,
      ValueChanged<UserPrefs> update,
    ) builder,
  ) {
    Navigator.of(context, rootNavigator: true).push(
      CupertinoPageRoute(
        builder: (_) => _SettingsSubPage(
          title: title,
          initialPrefs: prefs,
          onUpdatePrefs: onUpdatePrefs,
          builder: builder,
        ),
      ),
    );
  }

  Widget _header(String text, Color color) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.7,
          color: color,
        ),
      ),
    );
  }

  Widget _switchTile({
    required IconData icon,
    required Color iconColor,
    required String title,
    String? subtitle,
    required bool value,
    required Color primary,
    required Color secondary,
    required ValueChanged<bool> onChanged,
  }) {
    return GlassListTile(
      leading: Icon(icon, size: 18, color: iconColor),
      title: Text(title, style: TextStyle(color: primary)),
      subtitle: subtitle != null
          ? Text(subtitle, style: TextStyle(fontSize: 12, color: secondary))
          : null,
      trailing: GlassSwitch(value: value, onChanged: onChanged),
    );
  }
}

class _SettingsSubPage extends StatefulWidget {
  final String title;
  final UserPrefs initialPrefs;
  final ValueChanged<UserPrefs> onUpdatePrefs;
  final List<Widget> Function(
    BuildContext ctx,
    UserPrefs current,
    ValueChanged<UserPrefs> update,
  ) builder;

  const _SettingsSubPage({
    required this.title,
    required this.initialPrefs,
    required this.onUpdatePrefs,
    required this.builder,
  });

  @override
  State<_SettingsSubPage> createState() => _SettingsSubPageState();
}

class _SettingsSubPageState extends State<_SettingsSubPage> {
  late UserPrefs _current;

  @override
  void initState() {
    super.initState();
    _current = widget.initialPrefs;
  }

  void _update(UserPrefs next) {
    setState(() => _current = next);
    widget.onUpdatePrefs(next);
  }

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      backgroundColor: LokalTheme.bg(context),
      navigationBar: CupertinoNavigationBar(
        middle: Text(widget.title),
        backgroundColor: LokalTheme.card(context).withValues(alpha: 0.85),
      ),
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            GlassGroupedSection(
              surfaceStyle: GlassSurfaceStyle.solid,
              margin: EdgeInsets.zero,
              children: widget.builder(context, _current, _update),
            ),
          ],
        ),
      ),
    );
  }
}
