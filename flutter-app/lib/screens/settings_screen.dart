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
                        if (!opened || !context.mounted) return;
                        GlassToast.show(
                          context,
                          message:
                              'Could not open GitHub. Check your browser and try again.',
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

  void _openImportCustomJson(BuildContext context) {
    final jsonCtrl = TextEditingController();
    String? errorMsg;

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

            void importJson() {
              try {
                final decoded = jsonDecode(jsonCtrl.text.trim());
                if (decoded is! Map || decoded['games'] is! Map) {
                  setSheet(() => errorMsg =
                      'Invalid format. Expected {"games": {"impostor": [...]}}.');
                  return;
                }
                final gamesMap = (decoded['games'] as Map).map(
                  (k, v) => MapEntry(
                    k.toString(),
                    (v as List?)?.map((e) => e.toString()).toList() ??
                        const <String>[],
                  ),
                );
                onUpdatePrefs(prefs.copyWith(customWordLists: gamesMap));
                Navigator.of(sheetCtx).pop();
                GlassToast.show(
                  context,
                  message:
                      'Imported custom lists for ${gamesMap.length} games!',
                );
              } catch (e) {
                setSheet(() => errorMsg = 'Invalid JSON: $e');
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
                            'Import Custom JSON',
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
                      'Paste your Master JSON below. In LAN games, only the Host needs custom words.',
                      style: TextStyle(fontSize: 13, color: secondary),
                    ),
                    const SizedBox(height: 12),
                    GlassButton.custom(
                      onTap: () async {
                        final uri = Uri.parse(
                          'https://github.com/agnelfranciso/LOKAL/blob/master/CUSTOM.md',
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
                        'How to do it',
                        style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: LokalTheme.blue),
                      ),
                    ),
                    const SizedBox(height: 14),
                    CupertinoTextField(
                      controller: jsonCtrl,
                      maxLines: 7,
                      placeholder: '{"version": 1, "games": {...}}',
                      placeholderStyle: TextStyle(color: secondary),
                      style: TextStyle(
                        color: primary,
                        fontSize: 13,
                        fontFamily: 'SFPro',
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
                    const SizedBox(height: 14),
                    GlassButton.custom(
                      onTap: importJson,
                      width: double.infinity,
                      height: 50,
                      shape: LokalTheme.btnShape,
                      style: GlassButtonStyle.prominent,
                      tintColor: LokalTheme.blue,
                      child: const Text(
                        'Import Master JSON',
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
                                onTap: () => _openImportCustomJson(ctx),
                                leading: const Icon(
                                    CupertinoIcons.doc_text_fill,
                                    size: 18,
                                    color: LokalTheme.orange),
                                title: Text('Import Custom JSON',
                                    style: TextStyle(
                                        fontWeight: FontWeight.w600,
                                        color: LokalTheme.primaryText(ctx))),
                                subtitle: Text(
                                  'Import master JSON & view CUSTOM.md guide',
                                  style: TextStyle(
                                      fontSize: 12,
                                      color: LokalTheme.secondaryText(ctx)),
                                ),
                                trailing: Icon(CupertinoIcons.chevron_right,
                                    size: 15,
                                    color: LokalTheme.secondaryText(ctx)),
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
                        leading: Icon(CupertinoIcons.tag_fill,
                            size: 18, color: secondary),
                        title:
                            Text('Version', style: TextStyle(color: primary)),
                        trailing: Text('1.0.1 · Free & Ad-Free',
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
