import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import '../games/game_launcher.dart';
import '../models/app_prefs.dart';
import '../models/game_catalog.dart';
import '../services/deep_link_service.dart';
import '../services/lan_session.dart';
import '../theme/lokal_theme.dart';
import '../widgets/lokal_widgets.dart';

class LanLobbyScreen extends StatefulWidget {
  final GameInfo game;
  final UserPrefs prefs;
  final ValueChanged<UserPrefs> onUpdatePrefs;
  final LanSession lanSession;

  const LanLobbyScreen({
    super.key,
    required this.game,
    required this.prefs,
    required this.onUpdatePrefs,
    required this.lanSession,
  });

  @override
  State<LanLobbyScreen> createState() => _LanLobbyScreenState();
}

class _LanLobbyScreenState extends State<LanLobbyScreen> {
  bool _launchedGame = false;
  bool _copiedLink = false;
  int _impostorMode = 0; // 0: Classic, 1: Sus, 2: Timer
  int _rounds = 5;

  @override
  void initState() {
    super.initState();
    widget.lanSession.addListener(_onSessionChange);
    widget.lanSession.onGameStarted = _handleGameStarted;
    widget.lanSession.onRoomEnded = _handleRoomEnded;
    if (widget.lanSession.inGame) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _handleGameStarted());
    }
  }

  @override
  void dispose() {
    widget.lanSession.removeListener(_onSessionChange);
    if (widget.lanSession.onGameStarted == _handleGameStarted) {
      widget.lanSession.onGameStarted = null;
    }
    if (widget.lanSession.onRoomEnded == _handleRoomEnded) {
      widget.lanSession.onRoomEnded = null;
    }
    super.dispose();
  }

  void _onSessionChange() {
    if (mounted) setState(() {});
  }

  void _handleGameStarted() {
    if (!mounted || _launchedGame) return;
    _launchedGame = true;
    Navigator.of(context)
        .push(
      CupertinoPageRoute(
        builder: (_) => GameLauncher.buildLanScreen(
          game: widget.game,
          prefs: widget.prefs,
          onUpdatePrefs: widget.onUpdatePrefs,
          lanSession: widget.lanSession,
        ),
      ),
    )
        .then((_) {
      _launchedGame = false;
      if (mounted && !widget.lanSession.isActive) {
        Navigator.of(context).pop();
      }
    });
  }

  void _handleRoomEnded(String reason) {
    if (!mounted) return;
    showGlassConfirmationDialog(
      context: context,
      title: 'Room Closed',
      message: reason,
      actions: [
        GlassConfirmationDialogAction(
          label: 'OK',
          isPrimary: true,
          onPressed: () {
            if (mounted) Navigator.of(context).pop();
          },
        ),
      ],
    );
  }

  void _startGame() {
    final settings = <String, dynamic>{
      'impostorMode': _impostorMode,
      'rounds': _rounds,
      'familySafe': widget.prefs.familySafe,
      'customWordLists': widget.prefs.customWordLists,
    };
    widget.lanSession.startGame(settings);
    _handleGameStarted();
  }

  bool _leaving = false;

  Future<void> _leaveOrClose() async {
    if (_leaving || !mounted) return;
    final isHost = widget.lanSession.isHost;
    var confirmed = false;
    await showGlassConfirmationDialog(
      context: context,
      title: isHost ? 'Close LAN Room?' : 'Leave LAN Room?',
      message: isHost
          ? 'Leaving will immediately close the LAN server and disconnect all players.'
          : 'Are you sure you want to leave this LAN room?',
      actions: [
        GlassConfirmationDialogAction(
          label: isHost ? 'Close Room' : 'Leave Room',
          isDestructive: isHost,
          isPrimary: !isHost,
          onPressed: () => confirmed = true,
        ),
      ],
    );
    if (!confirmed || !mounted) return;
    _leaving = true;
    await widget.lanSession.leaveOrClose();
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.lanSession;
    final primary = LokalTheme.primaryText(context);
    final secondary = LokalTheme.secondaryText(context);
    final card = LokalTheme.card(context);
    final border = LokalTheme.border(context);
    final isHost = s.isHost;
    final players = s.players;
    final canStart = players.length >= widget.game.minPlayers;
    final displayCode = s.roomCode
        .replaceAllMapped(RegExp(r'(.{4})'), (match) => '${match[1]} ')
        .trim();

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _leaveOrClose();
      },
      child: CupertinoPageScaffold(
        backgroundColor: LokalTheme.bg(context),
      child: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 900),
            child: Column(
              children: [
                GameTopBar(
                  title: '${widget.game.title} Lobby',
                  subtitle:
                      isHost ? 'You are the Host (Admin)' : 'Connected via LAN',
                  accent: widget.game.accent,
                  onClose: _leaveOrClose,
                  actions: [
                    GlassIconButton(
                      icon: Icon(CupertinoIcons.question_circle,
                          size: 18, color: primary),
                      onPressed: () => showGameRulesSheet(context, widget.game),
                    ),
                  ],
                ),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                    physics: const BouncingScrollPhysics(),
                    children: [
                      // Room Code Hero Card
                      Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: card,
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(
                            color: widget.game.accent.withValues(alpha: 0.4),
                            width: 1,
                          ),
                        ),
                        child: Column(
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 10, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: (s.isPublic
                                            ? LokalTheme.green
                                            : LokalTheme.orange)
                                        .withValues(alpha: 0.16),
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Text(
                                    s.isPublic
                                        ? 'PUBLIC LAN ROOM'
                                        : 'PRIVATE ROOM',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: s.isPublic
                                          ? LokalTheme.green
                                          : LokalTheme.orange,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            GestureDetector(
                              onTap: () {
                                Clipboard.setData(
                                    ClipboardData(text: s.roomCode));
                                HapticFeedback.selectionClick();
                              },
                              child: Text(
                                displayCode,
                                textAlign: TextAlign.center,
                                maxLines: s.roomCode.length > 4 ? 2 : 1,
                                style: TextStyle(
                                  fontSize: s.roomCode.length > 4 ? 21 : 44,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: s.roomCode.length > 4 ? 2 : 12,
                                  color: primary,
                                ),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Tap code to copy · Host IP: ${s.hostIp}:${s.wsPort}',
                              style: TextStyle(fontSize: 12, color: secondary),
                            ),
                            if (s.roomCode.length == 4) ...[
                              const SizedBox(height: 12),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  CupertinoButton(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 14, vertical: 8),
                                    color: (_copiedLink
                                            ? LokalTheme.green
                                            : primary)
                                        .withValues(alpha: 0.1),
                                    borderRadius: BorderRadius.circular(99),
                                    onPressed: () {
                                      final shareUrl =
                                          'https://lokal-party.vercel.app/room=${s.roomCode}';
                                      Clipboard.setData(
                                          ClipboardData(text: shareUrl));
                                      HapticFeedback.selectionClick();
                                      setState(() => _copiedLink = true);
                                      Future.delayed(const Duration(seconds: 2),
                                          () {
                                        if (mounted) {
                                          setState(() => _copiedLink = false);
                                        }
                                      });
                                    },
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          _copiedLink
                                              ? CupertinoIcons
                                                  .check_mark_circled_solid
                                              : CupertinoIcons.doc_on_doc,
                                          size: 15,
                                          color: _copiedLink
                                              ? LokalTheme.green
                                              : primary,
                                        ),
                                        const SizedBox(width: 6),
                                        Text(
                                          _copiedLink ? 'Copied' : 'Copy Link',
                                          style: TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w600,
                                            color: _copiedLink
                                                ? LokalTheme.green
                                                : primary,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  CupertinoButton(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 16, vertical: 8),
                                    color: LokalTheme.blue
                                        .withValues(alpha: 0.18),
                                    borderRadius: BorderRadius.circular(99),
                                    onPressed: () {
                                      HapticFeedback.selectionClick();
                                      DeepLinkService.instance
                                          .shareRoomInvite(s.roomCode);
                                    },
                                    child: const Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          CupertinoIcons.share,
                                          size: 15,
                                          color: LokalTheme.blue,
                                        ),
                                        SizedBox(width: 6),
                                        Text(
                                          'Share',
                                          style: TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w700,
                                            color: LokalTheme.blue,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ],
                            if (isHost) ...[
                              const SizedBox(height: 14),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    'Public Room',
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                      color: primary,
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  GlassSwitch(
                                    value: s.isPublic,
                                    onChanged: (v) => s.setRoomVisibility(v),
                                  ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      ),

                      const SizedBox(height: 20),
                      Row(
                        children: [
                          Text(
                            'PLAYERS (${players.length}/${widget.game.maxPlayers})',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.7,
                              color: secondary,
                            ),
                          ),
                          const Spacer(),
                          Text(
                            'Min ${widget.game.minPlayers}',
                            style: TextStyle(fontSize: 12, color: secondary),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),

                      GlassGroupedSection(
                        surfaceStyle: GlassSurfaceStyle.solid,
                        margin: EdgeInsets.zero,
                        children: [
                          for (final p in players)
                            GlassListTile(
                              leading: PlayerAvatar(player: p, size: 38),
                              title: Row(
                                children: [
                                  Text(
                                    p.name,
                                    style: TextStyle(
                                      fontWeight: FontWeight.w600,
                                      color: primary,
                                    ),
                                  ),
                                  if (p.isHost) ...[
                                    const SizedBox(width: 8),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 7, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: LokalTheme.blue
                                            .withValues(alpha: 0.16),
                                        borderRadius: BorderRadius.circular(99),
                                      ),
                                      child: const Text(
                                        'HOST',
                                        style: TextStyle(
                                          fontSize: 10,
                                          fontWeight: FontWeight.w700,
                                          color: LokalTheme.blue,
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                              subtitle: Text(
                                p.isConnected
                                    ? 'Ready in lobby'
                                    : 'Reconnecting…',
                                style:
                                    TextStyle(fontSize: 12, color: secondary),
                              ),
                              trailing: isHost && !p.isHost
                                  ? CupertinoButton(
                                      padding: EdgeInsets.zero,
                                      minimumSize: const Size(28, 28),
                                      onPressed: () {
                                        showCupertinoModalPopup<void>(
                                          context: context,
                                          builder: (sheetCtx) =>
                                              CupertinoActionSheet(
                                            title: Text('Manage ${p.name}'),
                                            message: const Text(
                                                'Remove lets them rejoin; Ban hides this room from them until you unban.'),
                                            actions: [
                                              CupertinoActionSheetAction(
                                                onPressed: () {
                                                  Navigator.of(sheetCtx).pop();
                                                  s.kickPlayer(p.id, ban: false);
                                                },
                                                child: const Text('Remove'),
                                              ),
                                              CupertinoActionSheetAction(
                                                isDestructiveAction: true,
                                                onPressed: () {
                                                  Navigator.of(sheetCtx).pop();
                                                  s.kickPlayer(p.id, ban: true);
                                                },
                                                child: const Text('Ban'),
                                              ),
                                            ],
                                            cancelButton:
                                                CupertinoActionSheetAction(
                                              onPressed: () =>
                                                  Navigator.of(sheetCtx).pop(),
                                              child: const Text('Cancel'),
                                            ),
                                          ),
                                        );
                                      },
                                      child: const Icon(
                                        CupertinoIcons.minus_circle_fill,
                                        size: 20,
                                        color: LokalTheme.red,
                                      ),
                                    )
                                  : null,
                            ),
                        ],
                      ),

                      if (isHost && s.bannedPlayers.isNotEmpty) ...[
                        const SizedBox(height: 18),
                        Text(
                          'BANNED PLAYERS (${s.bannedPlayers.length})',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.7,
                            color: secondary,
                          ),
                        ),
                        const SizedBox(height: 8),
                        GlassGroupedSection(
                          surfaceStyle: GlassSurfaceStyle.solid,
                          margin: EdgeInsets.zero,
                          children: [
                            for (final b in s.bannedPlayers)
                              GlassListTile(
                                title: Text(
                                  b['name'] ?? 'Player',
                                  style: TextStyle(
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w600,
                                    color: primary,
                                  ),
                                ),
                                subtitle: Text(
                                  'Cannot discover or join this room',
                                  style: TextStyle(
                                      fontSize: 12, color: secondary),
                                ),
                                trailing: CupertinoButton(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 12, vertical: 4),
                                  color: LokalTheme.blue.withValues(alpha: 0.16),
                                  borderRadius: BorderRadius.circular(99),
                                  onPressed: () =>
                                      s.unbanPlayer(b['id'] ?? ''),
                                  child: const Text(
                                    'Unban',
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w700,
                                      color: LokalTheme.blue,
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ],

                      if (isHost && widget.game.id == 'impostor') ...[
                        const SizedBox(height: 20),
                        Text(
                          'IMPOSTOR MODE',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.7,
                            color: secondary,
                          ),
                        ),
                        const SizedBox(height: 8),
                        GlassSegmentedControl(
                          segments: const [
                            GlassSegment(label: 'Classic'),
                            GlassSegment(label: 'Sus Mode'),
                            GlassSegment(label: 'Timer'),
                          ],
                          selectedIndex: _impostorMode,
                          onSegmentSelected: (idx) =>
                              setState(() => _impostorMode = idx),
                        ),
                      ],

                      if (isHost &&
                          (widget.game.id == 'comedy_god' ||
                              widget.game.id == 'fake_it' ||
                              widget.game.id == 'a_or_b')) ...[
                        const SizedBox(height: 20),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 12),
                          decoration: BoxDecoration(
                            color: card,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(color: border),
                          ),
                          child: Row(
                            children: [
                              Text(
                                'Rounds',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                  color: primary,
                                ),
                              ),
                              const Spacer(),
                              GlassStepper(
                                value: _rounds.toDouble(),
                                min: 3,
                                max: 15,
                                step: 1,
                                onChanged: (v) =>
                                    setState(() => _rounds = v.toInt()),
                              ),
                              const SizedBox(width: 10),
                              Text(
                                '$_rounds',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  color: widget.game.accent,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],

                      const SizedBox(height: 20),
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: card,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: border, width: 0.8),
                        ),
                        child: Text(
                          'This room is dedicated to ${widget.game.title}. If the host leaves the lobby, the next connected player takes control. The room still depends on the original host app staying open.',
                          style: TextStyle(
                              fontSize: 12.5, height: 1.35, color: secondary),
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 6, 16, 14),
                  child: Column(
                    children: [
                      if (isHost)
                        GlassButton.custom(
                          enabled: canStart,
                          onTap: canStart ? _startGame : () {},
                          width: double.infinity,
                          height: 52,
                          shape: LokalTheme.btnShape,
                          style: GlassButtonStyle.prominent,
                          tintColor: canStart ? widget.game.accent : secondary,
                          child: Text(
                            canStart
                                ? 'Start ${widget.game.title}'
                                : 'Need ${widget.game.minPlayers}+ Players (${players.length}/${widget.game.minPlayers})',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: CupertinoColors.white,
                            ),
                          ),
                        )
                      else
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          decoration: BoxDecoration(
                            color: card,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: border),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const CupertinoActivityIndicator(radius: 8),
                              const SizedBox(width: 10),
                              Text(
                                'Waiting for host to start ${widget.game.title}…',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: primary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      const SizedBox(height: 10),
                      GlassButton.custom(
                        onTap: _leaveOrClose,
                        width: double.infinity,
                        height: 48,
                        shape: LokalTheme.btnShape,
                        style: GlassButtonStyle.filled,
                        tintColor: LokalTheme.red,
                        child: Text(
                          isHost ? 'Close Room' : 'Leave Room',
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: LokalTheme.red,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
    );
  }
}
