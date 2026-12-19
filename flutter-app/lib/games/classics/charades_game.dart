import 'dart:async';
import 'dart:math';
import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import '../../data/prompts_classics.dart';
import '../../models/app_prefs.dart';
import '../../models/game_catalog.dart';
import '../../models/player.dart';
import '../../theme/lokal_theme.dart';
import '../../widgets/lokal_widgets.dart';

class CharadesGameScreen extends StatefulWidget {
  final GameInfo game;
  final List<Player> players;
  final UserPrefs prefs;

  const CharadesGameScreen({
    super.key,
    required this.game,
    required this.players,
    required this.prefs,
  });

  @override
  State<CharadesGameScreen> createState() => _CharadesGameScreenState();
}

class _CharadesGameScreenState extends State<CharadesGameScreen> {
  final _rng = Random();
  late List<Player> _players;
  int _playerIdx = 0;
  int _round = 1;
  bool _acting = false;
  bool _wordVisible = false;
  int _secondsLeft = 60;
  Timer? _timer;
  late String _word;
  bool _finished = false;

  late final List<String> _pool = [
    ...ClassicsData.tiltDecks['Act It Out']!,
    ...ClassicsData.tiltDecks['Animals']!,
    ...ClassicsData.tiltDecks['Movies & TV']!,
  ];

  int get _maxRounds => _players.length;

  @override
  void initState() {
    super.initState();
    _players = widget.players.map((p) => p.copyWith()).toList();
    _pickWord();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _pickWord() {
    _word = _pool[_rng.nextInt(_pool.length)];
  }

  void _startActing() {
    _timer?.cancel();
    _acting = true;
    _wordVisible = false;
    _secondsLeft = 60;
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      if (_secondsLeft > 1) {
        setState(() => _secondsLeft--);
      } else {
        _secondsLeft = 0;
        _timer?.cancel();
        if (widget.prefs.hapticsEnabled) HapticFeedback.heavyImpact();
        _endTurn();
      }
    });
    setState(() {});
  }

  void _gotIt() {
    if (!_acting) return;
    if (widget.prefs.hapticsEnabled) HapticFeedback.mediumImpact();
    _players[_playerIdx].score += 1;
    _wordVisible = false;
    _pickWord();
    setState(() {});
  }

  void _skipWord() {
    if (!_acting) return;
    _wordVisible = false;
    _pickWord();
    setState(() {});
  }

  void _endTurn() {
    _timer?.cancel();
    _acting = false;
    _wordVisible = false;
    if (_round >= _maxRounds) {
      setState(() => _finished = true);
      return;
    }
    _round++;
    _playerIdx = (_playerIdx + 1) % _players.length;
    _pickWord();
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final primary = LokalTheme.primaryText(context);
    final secondary = LokalTheme.secondaryText(context);
    final card = LokalTheme.card(context);
    final border = LokalTheme.border(context);
    final current = _players[_playerIdx];

    return CupertinoPageScaffold(
      backgroundColor: LokalTheme.bg(context),
      child: SafeArea(
        child: Column(
          children: [
            GameTopBar(
              title: 'Charades',
              subtitle: 'Turn $_round of $_maxRounds · ${current.name}',
              accent: widget.game.accent,
              onClose: () => Navigator.of(context).pop(),
              actions: [
                GlassIconButton(
                  icon: Icon(CupertinoIcons.question_circle,
                      size: 18, color: primary),
                  onPressed: () => showGameRulesSheet(context, widget.game),
                ),
              ],
            ),
            Expanded(
              child: _finished
                  ? GameEndView(
                      title: 'Charades Curtain Call!',
                      subtitle: 'Each player gets one 60-second turn.',
                      accent: widget.game.accent,
                      players: _players,
                      canReplay: true,
                      onReplay: () {
                        for (final p in _players) {
                          p.score = 0;
                        }
                        _round = 1;
                        _playerIdx = 0;
                        _finished = false;
                        _pickWord();
                        setState(() {});
                      },
                      onExit: () => Navigator.of(context).pop(),
                    )
                  : Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        children: [
                          PlayerAvatar(player: current, size: 58),
                          const SizedBox(height: 10),
                          Text('${current.name} is Acting!',
                              style: TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.w700,
                                  color: primary)),
                          const Spacer(),
                          GestureDetector(
                            onTap: () =>
                                setState(() => _wordVisible = !_wordVisible),
                            child: Container(
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(
                                  vertical: 42, horizontal: 24),
                              decoration: BoxDecoration(
                                color: card,
                                borderRadius: BorderRadius.circular(26),
                                border: Border.all(
                                  color: _acting
                                      ? widget.game.accent
                                          .withValues(alpha: 0.5)
                                      : border,
                                ),
                              ),
                              child: Column(
                                children: [
                                  if (_acting)
                                    Text('${_secondsLeft}s',
                                        style: TextStyle(
                                            fontSize: 36,
                                            fontWeight: FontWeight.w700,
                                            color: _secondsLeft <= 10
                                                ? LokalTheme.red
                                                : widget.game.accent))
                                  else ...[
                                    Icon(
                                      _wordVisible
                                          ? CupertinoIcons.eye_fill
                                          : CupertinoIcons.eye_slash_fill,
                                      size: 36,
                                      color: widget.game.accent,
                                    ),
                                    const SizedBox(height: 10),
                                    Text(
                                      _wordVisible
                                          ? _word
                                          : 'Tap to Peek Secret Word',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        fontSize: 26,
                                        fontWeight: FontWeight.w700,
                                        color: primary,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      _wordVisible
                                          ? 'Tap again to hide before acting'
                                          : 'Don’t let the room see!',
                                      style: TextStyle(
                                          fontSize: 13, color: secondary),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ),
                          const Spacer(),
                          if (!_acting)
                            GlassButton.custom(
                              onTap: _startActing,
                              width: double.infinity,
                              height: 54,
                              shape: LokalTheme.btnShape,
                              style: GlassButtonStyle.prominent,
                              tintColor: widget.game.accent,
                              child: const Text('Start 60s Round & Act!',
                                  style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w600,
                                      color: CupertinoColors.white)),
                            )
                          else
                            Row(
                              children: [
                                Expanded(
                                  child: GlassButton.custom(
                                    onTap: _skipWord,
                                    height: 52,
                                    shape: LokalTheme.btnShape,
                                    style: GlassButtonStyle.filled,
                                    tintColor: LokalTheme.orange,
                                    child: const Text('Skip Word',
                                        style: TextStyle(
                                            fontWeight: FontWeight.w600,
                                            color: LokalTheme.orange)),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: GlassButton.custom(
                                    onTap: _gotIt,
                                    height: 52,
                                    shape: LokalTheme.btnShape,
                                    style: GlassButtonStyle.prominent,
                                    tintColor: LokalTheme.green,
                                    child: const Text('Got It! (+1)',
                                        style: TextStyle(
                                            fontWeight: FontWeight.w600,
                                            color: CupertinoColors.white)),
                                  ),
                                ),
                              ],
                            ),
                        ],
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
