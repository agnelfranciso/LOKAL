import 'dart:math';
import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import '../../data/shared_prompts.dart';
import '../../models/app_prefs.dart';
import '../../models/game_catalog.dart';
import '../../models/player.dart';
import '../../theme/lokal_theme.dart';
import '../../widgets/lokal_widgets.dart';

class KnowYourFriendGameScreen extends StatefulWidget {
  final GameInfo game;
  final List<Player> players;
  final UserPrefs prefs;

  const KnowYourFriendGameScreen({
    super.key,
    required this.game,
    required this.players,
    required this.prefs,
  });

  @override
  State<KnowYourFriendGameScreen> createState() =>
      _KnowYourFriendGameScreenState();
}

class _KnowYourFriendGameScreenState extends State<KnowYourFriendGameScreen> {
  final _rng = Random();
  late List<Player> _players;
  int _subjectIdx = 0;
  int _round = 1;
  String _topic = '';
  List<String> _subjectOrder = [];
  List<String> _guessOrder = [];
  // Phases: subject_rank -> pass_guesser -> guess -> reveal -> finished
  String _phase = 'subject_rank';
  int _lastDelta = 0;

  @override
  void initState() {
    super.initState();
    _players = widget.players.map((p) => p.copyWith()).toList();
    _startTurn();
  }

  void _startTurn() {
    const packs = SharedPrompts.knowYourFriendPacks;
    final pack = packs[_rng.nextInt(packs.length)];
    _topic = pack.$1;
    _subjectOrder = List<String>.from(pack.$2)..shuffle(_rng);
    _guessOrder = List<String>.from(_subjectOrder)..shuffle(_rng);
    _phase = 'subject_rank';
    setState(() {});
  }

  void _moveItem(List<String> list, int idx, int delta) {
    final target = idx + delta;
    if (target < 0 || target >= list.length) return;
    if (widget.prefs.hapticsEnabled) HapticFeedback.selectionClick();
    setState(() {
      final item = list.removeAt(idx);
      list.insert(target, item);
    });
  }

  void _scoreGuess() {
    var pts = 0;
    for (var i = 0; i < _subjectOrder.length; i++) {
      final item = _subjectOrder[i];
      final guessIdx = _guessOrder.indexOf(item);
      final diff = (i - guessIdx).abs();
      if (diff == 0) {
        pts += 2;
      } else if (diff == 1) {
        pts += 1;
      }
    }
    final guesser = _players[(_subjectIdx + 1) % _players.length];
    guesser.score += pts;
    _lastDelta = pts;
    if (widget.prefs.hapticsEnabled) HapticFeedback.mediumImpact();
    setState(() => _phase = 'reveal');
  }

  void _nextTurn() {
    if (_round >= _players.length) {
      setState(() => _phase = 'finished');
    } else {
      _round++;
      _subjectIdx = (_subjectIdx + 1) % _players.length;
      _startTurn();
    }
  }

  @override
  Widget build(BuildContext context) {
    final primary = LokalTheme.primaryText(context);
    final secondary = LokalTheme.secondaryText(context);
    final card = LokalTheme.card(context);
    final border = LokalTheme.border(context);

    final subject = _players[_subjectIdx];
    final guesser = _players[(_subjectIdx + 1) % _players.length];

    return CupertinoPageScaffold(
      backgroundColor: LokalTheme.bg(context),
      child: SafeArea(
        child: Column(
          children: [
            GameTopBar(
              title: 'Know Your Friend',
              subtitle: 'Turn $_round of ${_players.length} · $_topic',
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
              child: switch (_phase) {
                'finished' => GameEndView(
                    title: 'Best Friends Crowned!',
                    subtitle: 'Exact spot = +2 pts · 1 spot off = +1 pt.',
                    accent: widget.game.accent,
                    players: _players,
                    canReplay: true,
                    onReplay: () {
                      for (final p in _players) {
                        p.score = 0;
                      }
                      _round = 1;
                      _subjectIdx = 0;
                      _startTurn();
                    },
                    onExit: () => Navigator.of(context).pop(),
                  ),
                'pass_guesser' => LayoutBuilder(
                    builder: (context, constraints) => SingleChildScrollView(
                      padding: const EdgeInsets.all(20),
                      physics: const BouncingScrollPhysics(),
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          minHeight: (constraints.maxHeight - 40)
                              .clamp(0.0, double.infinity),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            PlayerAvatar(player: guesser, size: 68),
                            const SizedBox(height: 14),
                            Text(
                              'Pass phone to ${guesser.name}',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.w700,
                                color: primary,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              '${subject.name} locked in their $_topic ranking. Guess their order from #1 (Favorite) to #5!',
                              textAlign: TextAlign.center,
                              style:
                                  TextStyle(fontSize: 14.5, color: secondary),
                            ),
                            const SizedBox(height: 24),
                            GlassButton.custom(
                              onTap: () => setState(() => _phase = 'guess'),
                              width: double.infinity,
                              height: 52,
                              shape: LokalTheme.btnShape,
                              style: GlassButtonStyle.prominent,
                              tintColor: widget.game.accent,
                              child: Text(
                                'Start ${guesser.name}’s Guess',
                                style: const TextStyle(
                                  fontSize: 16,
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
                'reveal' =>
                  _buildReveal(primary, secondary, card, border, subject, guesser),
                _ => _buildRanker(
                    primary,
                    secondary,
                    card,
                    border,
                    _phase == 'subject_rank' ? subject : guesser,
                    _phase == 'subject_rank',
                  ),
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRanker(
    Color primary,
    Color secondary,
    Color card,
    Color border,
    Player active,
    bool isSubject,
  ) {
    final list = isSubject ? _subjectOrder : _guessOrder;
    return ListView(
      padding: const EdgeInsets.all(20),
      physics: const BouncingScrollPhysics(),
      children: [
        Row(
          children: [
            PlayerAvatar(player: active, size: 42),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isSubject
                        ? '${active.name}: Rank $_topic'
                        : '${active.name}: Guess the Order',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: primary,
                    ),
                  ),
                  Text(
                    '#1 = Favorite · #5 = Least favorite',
                    style: TextStyle(fontSize: 12.5, color: secondary),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        for (var i = 0; i < list.length; i++)
          Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: card,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: border),
            ),
            child: Row(
              children: [
                Container(
                  width: 28,
                  height: 28,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: widget.game.accent.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '${i + 1}',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      color: widget.game.accent,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    list[i],
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: primary,
                    ),
                  ),
                ),
                CupertinoButton(
                  padding: const EdgeInsets.all(6),
                  minimumSize: const Size(32, 32),
                  onPressed: i == 0 ? null : () => _moveItem(list, i, -1),
                  child: Icon(
                    CupertinoIcons.chevron_up,
                    size: 18,
                    color: i == 0 ? secondary.withValues(alpha: 0.3) : primary,
                  ),
                ),
                CupertinoButton(
                  padding: const EdgeInsets.all(6),
                  minimumSize: const Size(32, 32),
                  onPressed: i == list.length - 1
                      ? null
                      : () => _moveItem(list, i, 1),
                  child: Icon(
                    CupertinoIcons.chevron_down,
                    size: 18,
                    color: i == list.length - 1
                        ? secondary.withValues(alpha: 0.3)
                        : primary,
                  ),
                ),
              ],
            ),
          ),
        const SizedBox(height: 12),
        GlassButton.custom(
          onTap: () {
            if (isSubject) {
              setState(() => _phase = 'pass_guesser');
            } else {
              _scoreGuess();
            }
          },
          width: double.infinity,
          height: 52,
          shape: LokalTheme.btnShape,
          style: GlassButtonStyle.prominent,
          tintColor: widget.game.accent,
          child: Text(
            isSubject ? 'Lock In Secret Order' : 'Reveal Real Order!',
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: CupertinoColors.white,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildReveal(
    Color primary,
    Color secondary,
    Color card,
    Color border,
    Player subject,
    Player guesser,
  ) {
    return ListView(
      padding: const EdgeInsets.all(20),
      physics: const BouncingScrollPhysics(),
      children: [
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: card,
            borderRadius: BorderRadius.circular(20),
            border:
                Border.all(color: widget.game.accent.withValues(alpha: 0.45)),
          ),
          child: Column(
            children: [
              Text(
                '${guesser.name} scored +$_lastDelta pts!',
                style: TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.w800,
                  color: widget.game.accent,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '${subject.name}’s true $_topic order vs. ${guesser.name}’s guess',
                style: TextStyle(fontSize: 13, color: secondary),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        GlassGroupedSection(
          surfaceStyle: GlassSurfaceStyle.solid,
          margin: EdgeInsets.zero,
          children: [
            for (var i = 0; i < _subjectOrder.length; i++)
              Builder(builder: (_) {
                final item = _subjectOrder[i];
                final gIdx = _guessOrder.indexOf(item);
                final diff = (i - gIdx).abs();
                final pts = diff == 0 ? 2 : (diff == 1 ? 1 : 0);
                return GlassListTile(
                  leading: Text(
                    '#${i + 1}',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: widget.game.accent,
                    ),
                  ),
                  title: Text(item,
                      style: TextStyle(
                          fontWeight: FontWeight.w600, color: primary)),
                  subtitle: Text(
                    'Guessed #${gIdx + 1}',
                    style: TextStyle(fontSize: 12, color: secondary),
                  ),
                  trailing: Text(
                    '+$pts',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: pts == 2
                          ? LokalTheme.green
                          : (pts == 1 ? LokalTheme.orange : LokalTheme.red),
                    ),
                  ),
                );
              }),
          ],
        ),
        const SizedBox(height: 18),
        GlassButton.custom(
          onTap: _nextTurn,
          width: double.infinity,
          height: 52,
          shape: LokalTheme.btnShape,
          style: GlassButtonStyle.prominent,
          tintColor: widget.game.accent,
          child: Text(
            _round >= _players.length ? 'Final Scores' : 'Next Subject',
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: CupertinoColors.white,
            ),
          ),
        ),
      ],
    );
  }
}
