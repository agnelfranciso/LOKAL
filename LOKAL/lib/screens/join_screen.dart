import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import '../models/app_prefs.dart';
import '../models/game_catalog.dart';
import '../models/player.dart';
import '../services/deep_link_service.dart';
import '../services/lan_client.dart';
import '../services/lan_protocol.dart';
import '../services/lan_session.dart';
import '../theme/lokal_theme.dart';
import '../widgets/game_icon_badge.dart';
import 'lan_lobby_screen.dart';

class JoinScreen extends StatefulWidget {
  final UserPrefs prefs;
  final ValueChanged<UserPrefs> onUpdatePrefs;
  final LanSession lanSession;

  const JoinScreen({
    super.key,
    required this.prefs,
    required this.onUpdatePrefs,
    required this.lanSession,
  });

  @override
  State<JoinScreen> createState() => _JoinScreenState();
}

class _JoinScreenState extends State<JoinScreen> {
  final LanClient _scanner = LanClient();
  final TextEditingController _codeCtrl = TextEditingController();
  final TextEditingController _ipCtrl = TextEditingController();
  final FocusNode _codeFocusNode = FocusNode();

  List<RoomAnnouncement> _publicRooms = [];
  bool _joining = false;
  bool _showIpFallback = false;
  String? _statusError;
  LanNetworkStatus _netStatus = const LanNetworkStatus(
    hasLocalNetwork: true,
    isHotspot: false,
    localIp: '',
    broadcastTargets: [],
  );

  @override
  void initState() {
    super.initState();
    _scanner.localDeviceId = widget.prefs.deviceId;
    _codeFocusNode.addListener(_onCodeFocusChanged);
    DeepLinkService.instance.pendingRoomCode.addListener(_applyPendingRoomCode);
    _applyPendingRoomCode();
    _scanner.onRoomsUpdated = (rooms) {
      if (mounted) setState(() => _publicRooms = rooms);
    };
    _refreshNetworkAndScan();
  }

  void _applyPendingRoomCode() {
    final code = DeepLinkService.instance.pendingRoomCode.value;
    if (code == null || code.isEmpty) return;
    _codeCtrl.text = code;
    DeepLinkService.instance.clearPendingRoom();
    if (mounted) setState(() {});
  }

  void _onCodeFocusChanged() {
    if (mounted) setState(() {});
  }

  bool _shownNoWifiPopup = false;

  Future<void> _showNoWifiDialog() async {
    if (!mounted) return;
    await showGlassConfirmationDialog(
      context: context,
      title: 'Wi-Fi or Hotspot Required',
      message:
          'You’re currently on Mobile Data or offline. Connect to a Wi-Fi network or Personal Hotspot to join LAN multiplayer games.',
      showCancelButton: false,
      actions: [
        GlassConfirmationDialogAction(
          label: 'Understood',
          isPrimary: true,
          onPressed: () {},
        ),
      ],
    );
  }

  Future<void> _refreshNetworkAndScan({bool promptIfMissing = false}) async {
    final status = await LanNetworkHelper.inspect();
    if (!mounted) return;
    setState(() => _netStatus = status);
    if (status.hasLocalNetwork) {
      _shownNoWifiPopup = false;
      _scanner.startDiscovery();
    } else {
      _scanner.stopDiscovery();
      if (promptIfMissing && !_shownNoWifiPopup) {
        _shownNoWifiPopup = true;
        WidgetsBinding.instance
            .addPostFrameCallback((_) => _showNoWifiDialog());
      }
    }
  }

  @override
  void dispose() {
    DeepLinkService.instance.pendingRoomCode.removeListener(_applyPendingRoomCode);
    _scanner.stopDiscovery();
    _codeFocusNode.removeListener(_onCodeFocusChanged);
    _codeFocusNode.dispose();
    _codeCtrl.dispose();
    _ipCtrl.dispose();
    super.dispose();
  }

  Future<void> _joinByCode() async {
    final net = await LanNetworkHelper.inspect();
    if (!mounted) return;
    setState(() => _netStatus = net);
    if (!net.hasLocalNetwork) {
      await _showNoWifiDialog();
      return;
    }
    final code = LanProtocol.normalizeCode(_codeCtrl.text);
    if (!LanProtocol.isValidRoomCode(code)) {
      setState(
          () => _statusError = 'Enter the 4-character room code from the host.');
      return;
    }
    setState(() {
      _joining = true;
      _statusError = null;
    });

    final room = await _scanner.lookupRoomByCode(code);
    if (!mounted) return;
    if (room == null) {
      setState(() {
        _joining = false;
        _statusError =
            'No room found for "$code". The host may have closed the room, or it may be a Private room (use Host IP below if it’s private).';
      });
      return;
    }
    await _connectToRoom(room);
  }

  Future<void> _joinByIp() async {
    final net = await LanNetworkHelper.inspect();
    if (!mounted) return;
    setState(() => _netStatus = net);
    if (!net.hasLocalNetwork) {
      await _showNoWifiDialog();
      return;
    }
    final rawIp = _ipCtrl.text.trim();
    if (rawIp.isEmpty) {
      setState(() => _statusError = 'Enter the host IP shown in their lobby.');
      return;
    }
    final code = LanProtocol.normalizeCode(_codeCtrl.text);
    if (!LanProtocol.isValidRoomCode(code)) {
      setState(
          () => _statusError = 'Enter the 4-character room code from the host.');
      return;
    }
    setState(() {
      _joining = true;
      _statusError = null;
    });
    final roomInfo = await _scanner.fetchInfoFromHostIp(rawIp);
    if (!mounted) return;
    if (roomInfo == null) {
      setState(() {
        _joining = false;
        _statusError =
            'No open LOKAL room found at $rawIp. Make sure the host’s lobby is still open and you are on the same Wi-Fi.';
      });
      return;
    }
    await _connectToRoom(roomInfo.withCode(code));
  }

  Future<void> _connectToRoom(RoomAnnouncement room) async {
    final game = GameCatalog.maybeById(room.gameId);
    if (game == null) {
      setState(() => _joining = false);
      await showGlassConfirmationDialog(
        context: context,
        title: 'Unsupported Game',
        message:
            'UH OH! Your device doesn\'t support this game, either update your application or install the game the other user has!',
        showCancelButton: false,
        actions: [
          GlassConfirmationDialogAction(
            label: 'OK',
            isPrimary: true,
            onPressed: () {},
          ),
        ],
      );
      return;
    }

    setState(() {
      _joining = true;
      _statusError = null;
    });
    try {
      final me = Player(
        id: widget.prefs.deviceId,
        name: widget.prefs.playerName,
        colorIndex: widget.prefs.avatarColorIndex,
      );
      await widget.lanSession.joinRoom(room: room, me: me);
      if (!mounted) return;
      setState(() => _joining = false);

      await Navigator.of(context, rootNavigator: true).push(
        CupertinoPageRoute(
          builder: (_) => LanLobbyScreen(
            game: game,
            prefs: widget.prefs,
            onUpdatePrefs: widget.onUpdatePrefs,
            lanSession: widget.lanSession,
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      final msg = e
          .toString()
          .replaceFirst('Exception: ', '')
          .replaceFirst('Bad state: ', '');
      if (msg.contains('already started') || msg.contains('IN_PROGRESS')) {
        setState(() => _joining = false);
        await showGlassConfirmationDialog(
          context: context,
          title: 'Game Already Started',
          message:
              'This round is already in progress. You can join the room as soon as the host starts the next round!',
          showCancelButton: false,
          actions: [
            GlassConfirmationDialogAction(
              label: 'OK',
              isPrimary: true,
              onPressed: () {},
            ),
          ],
        );
        return;
      }
      setState(() {
        _joining = false;
        _statusError = msg;
      });
    }
  }

  Widget _buildCodeBoxes(
    Color primary,
    Color secondary,
    Color chip,
    Color border,
  ) {
    final code = _codeCtrl.text.toUpperCase();
    final hasFocus = _codeFocusNode.hasFocus;
    final activeIdx = code.length.clamp(0, 3);

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => _codeFocusNode.requestFocus(),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(4, (i) {
              final hasChar = i < code.length;
              final isActive = (hasFocus && i == activeIdx && !hasChar) ||
                  (hasFocus && i == 3 && code.length == 4);
              return Container(
                width: 58,
                height: 64,
                margin: EdgeInsets.only(right: i < 3 ? 10 : 0),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: chip,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: isActive
                        ? LokalTheme.blue
                        : hasChar
                            ? LokalTheme.blue.withValues(alpha: 0.45)
                            : border,
                    width: isActive ? 2 : 1,
                  ),
                ),
                child: Text(
                  hasChar ? code[i] : '',
                  style: TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w800,
                    color: primary,
                  ),
                ),
              );
            }),
          ),
          Positioned.fill(
            child: Opacity(
              opacity: 0.0,
              child: CupertinoTextField(
                controller: _codeCtrl,
                focusNode: _codeFocusNode,
                maxLength: 4,
                autocorrect: false,
                enableSuggestions: false,
                showCursor: false,
                textCapitalization: TextCapitalization.characters,
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[A-Za-z0-9]')),
                ],
                onChanged: (v) {
                  final upper = v.toUpperCase();
                  if (upper != v) {
                    _codeCtrl.value = TextEditingValue(
                      text: upper,
                      selection: TextSelection.collapsed(offset: upper.length),
                    );
                  }
                  if (upper.length == 4) {
                    HapticFeedback.selectionClick();
                  }
                  setState(() {});
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final primary = LokalTheme.primaryText(context);
    final secondary = LokalTheme.secondaryText(context);
    final card = LokalTheme.card(context);
    final border = LokalTheme.border(context);
    final chip = LokalTheme.chip(context);
    final topPad = MediaQuery.paddingOf(context).top + 60;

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
                  if (!_netStatus.hasLocalNetwork) ...[
                    Container(
                      margin: const EdgeInsets.only(bottom: 16),
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: card,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: border, width: 0.8),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: LokalTheme.orange.withValues(alpha: 0.16),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(CupertinoIcons.wifi_slash,
                                size: 20, color: LokalTheme.orange),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'No Wi-Fi or Hotspot',
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                    color: primary,
                                  ),
                                ),
                                Text(
                                  'Connect to Wi-Fi to scan & join',
                                  style: TextStyle(
                                      fontSize: 12.5, color: secondary),
                                ),
                              ],
                            ),
                          ),
                          GlassButton.custom(
                            onTap: () =>
                                _refreshNetworkAndScan(promptIfMissing: true),
                            width: 84,
                            height: 36,
                            shape: LokalTheme.btnShape,
                            style: GlassButtonStyle.filled,
                            tintColor: LokalTheme.blue,
                            child: const Text(
                              'Recheck',
                              style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: LokalTheme.blue),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ] else if (_netStatus.isHotspot) ...[
                    Container(
                      margin: const EdgeInsets.only(bottom: 16),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: LokalTheme.orange.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                            color: LokalTheme.orange.withValues(alpha: 0.4)),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(
                              CupertinoIcons.exclamationmark_triangle_fill,
                              size: 18,
                              color: LokalTheme.orange),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Hotspot detected. Connect to a normal Wi-Fi network for the best experience. Private rooms require the host IP and room key.',
                              style: TextStyle(
                                  fontSize: 12.5, height: 1.35, color: primary),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],

                  // Enter Room Code Card
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: card,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: border, width: 0.8),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 36,
                              height: 36,
                              decoration: BoxDecoration(
                                color: LokalTheme.blue.withValues(alpha: 0.16),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: const Icon(
                                CupertinoIcons.number,
                                size: 18,
                                color: LokalTheme.blue,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Room Code',
                                    style: TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.w700,
                                      color: primary,
                                    ),
                                  ),
                                  Text(
                                    '4-character code from the host',
                                    style: TextStyle(
                                        fontSize: 12.5, color: secondary),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        _buildCodeBoxes(primary, secondary, chip, border),
                        const SizedBox(height: 14),
                        if (_statusError != null) ...[
                          Text(
                            _statusError!,
                            style: const TextStyle(
                                fontSize: 12.5, color: LokalTheme.red),
                          ),
                          const SizedBox(height: 10),
                        ],
                        GlassButton.custom(
                          enabled: !_joining && _netStatus.hasLocalNetwork,
                          onTap: (_joining || !_netStatus.hasLocalNetwork)
                              ? () {}
                              : _joinByCode,
                          width: double.infinity,
                          height: 50,
                          shape: LokalTheme.btnShape,
                          style: GlassButtonStyle.prominent,
                          tintColor: LokalTheme.blue,
                          child: _joining
                              ? const CupertinoActivityIndicator(
                                  color: CupertinoColors.white)
                              : const Text(
                                  'Join Lobby',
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

                  const SizedBox(height: 24),
                  Row(
                    children: [
                      Text(
                        'PUBLIC ROOMS ON THIS WI-FI',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.7,
                          color: secondary,
                        ),
                      ),
                      const Spacer(),
                      const CupertinoActivityIndicator(radius: 7),
                    ],
                  ),
                  const SizedBox(height: 10),

                  if (_publicRooms.isEmpty)
                    Container(
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: card,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: border, width: 0.8),
                      ),
                      child: Column(
                        children: [
                          Icon(CupertinoIcons.wifi, size: 32, color: secondary),
                          const SizedBox(height: 10),
                          Text(
                            'Scanning for Public LAN Games…',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: primary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Make sure everyone is on the same Wi-Fi. Private rooms do not appear in scans; connect with the host IP and 4-character code.',
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 12.5, color: secondary),
                          ),
                        ],
                      ),
                    )
                  else
                    GlassGroupedSection(
                      surfaceStyle: GlassSurfaceStyle.solid,
                      margin: EdgeInsets.zero,
                      children: [
                        for (final r in _publicRooms)
                          GlassListTile(
                            onTap: _joining ? null : () => _connectToRoom(r),
                            leading: GameIconBadge(
                                game: GameCatalog.byId(r.gameId), size: 42),
                            title: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    r.gameTitle,
                                    style: TextStyle(
                                      fontWeight: FontWeight.w600,
                                      color: primary,
                                    ),
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 8, vertical: 3),
                                  decoration: BoxDecoration(
                                    color:
                                        LokalTheme.blue.withValues(alpha: 0.15),
                                    borderRadius: BorderRadius.circular(99),
                                  ),
                                  child: Text(
                                    r.code,
                                    style: const TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w700,
                                      color: LokalTheme.blue,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            subtitle: Text(
                              'Host: ${r.hostName} · ${r.playerCount}/${r.maxPlayers} players · ${r.inGame ? "In Game" : "Lobby"}',
                              style:
                                  TextStyle(fontSize: 12.5, color: secondary),
                            ),
                            trailing: Icon(
                              CupertinoIcons.chevron_right,
                              size: 15,
                              color: secondary,
                            ),
                          ),
                      ],
                    ),

                  const SizedBox(height: 18),
                  CupertinoButton(
                    padding: EdgeInsets.zero,
                    onPressed: () =>
                        setState(() => _showIpFallback = !_showIpFallback),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          _showIpFallback
                              ? CupertinoIcons.chevron_up
                              : CupertinoIcons.chevron_down,
                          size: 14,
                          color: secondary,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'Hotspot blocking broadcast? Connect via Host IP',
                          style: TextStyle(fontSize: 13, color: secondary),
                        ),
                      ],
                    ),
                  ),
                  if (_showIpFallback) ...[
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: card,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: border),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: CupertinoTextField(
                              controller: _ipCtrl,
                              placeholder: 'e.g. 192.168.43.1',
                              placeholderStyle: TextStyle(color: secondary),
                              style: TextStyle(color: primary, fontSize: 14),
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 10),
                              decoration: BoxDecoration(
                                color: chip,
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          GlassButton.custom(
                            enabled: !_joining,
                            onTap: _joining ? () {} : _joinByIp,
                            width: 90,
                            height: 40,
                            shape: LokalTheme.btnShape,
                            style: GlassButtonStyle.filled,
                            tintColor: LokalTheme.blue,
                            child: const Text(
                              'Connect',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: LokalTheme.blue,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ]),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
