import 'dart:math';
import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import '../../data/prompts_party.dart';
import '../../models/app_prefs.dart';
import '../../models/game_catalog.dart';
import '../../models/player.dart';
import '../../theme/lokal_theme.dart';
import '../../widgets/lokal_widgets.dart';

class _PartyCard {
  final String kind; // TRUTH, DARE, NEVER HAVE I EVER, MOST LIKELY, WILDCARD
  final String text;
  const _PartyCard(this.kind, this.text);
}

class PartyModeGameScreen extends StatefulWidget {
  final GameInfo game;
  final List<Player> players;
  final UserPrefs prefs;

  const PartyModeGameScreen({
    super.key,
    required this.game,
    required this.players,
    required this.prefs,
  });

  @override
  State<PartyModeGameScreen> createState() => _PartyModeGameScreenState();
}

class _PartyModeGameScreenState extends State<PartyModeGameScreen> {
  final _rng = Random();
  late List<Player> _players;
  int _idx = 0;
  int _round = 1;
  final int _maxRounds = 12;
  late _PartyCard _card;
  bool _finished = false;

  static const _wildcards = [
    'Everyone must freeze! Last person to freeze loses 1 point.',
    'Swap seats with the person across from you right now!',
    'Everyone point at the funniest person in the room on 3!',
    'Last person to touch something blue does a 10-second plank!',
    'The group invents a 5-second handshake — everyone does it!',
    'Talk in an accent until your next turn!',
  ];

  @override
  void initState() {
    super.initState();
    _players = widget.players.map((p) => p.copyWith()).toList();
    _drawCard();
  }

  void _drawCard() {
    final safe = widget.prefs.familySafe;
    final pool = <_PartyCard>[
      for (final t in PartyData.truthsFamily) _PartyCard('TRUTH', t),
      for (final d in PartyData.daresFamily) _PartyCard('DARE', d),
      for (final n in PartyData.neverHaveIEverFamily)
        _PartyCard('NEVER HAVE I EVER', n),
      for (final m in PartyData.mostLikely) _PartyCard('MOST LIKELY', m),
      for (final w in _wildcards) _PartyCard('WILDCARD', w),
      if (!safe) ...[
        for (final t in PartyData.truthsSpicy) _PartyCard('TRUTH', t),
        for (final d in PartyData.daresSpicy) _PartyCard('DARE', d),
        for (final n in PartyData.neverHaveIEverSpicy)
          _PartyCard('NEVER HAVE I EVER', n),
      ],
    ];
    _card = pool[_rng.nextInt(pool.length)];
    setState(() {});
  }

  void _next(int delta) {
    if (widget.prefs.hapticsEnabled) HapticFeedback.lightImpact();
    _players[_idx].score += delta;
    if (_round >= _maxRounds) {
      setState(() => _finished = true);
    } else {
      _round++;
      _idx = (_idx + 1) % _players.length;
      _drawCard();
    }
  }

  @override
  Widget build(BuildContext context) {
    final primary = LokalTheme.primaryText(context);
    final secondary = LokalTheme.secondaryText(context);
    final card = LokalTheme.card(context);
    final border = LokalTheme.border(context);
    final current = _players[_idx];

    return CupertinoPageScaffold(
      backgroundColor: LokalTheme.bg(context),
      child: SafeArea(
        child: Column(
          children: [
            GameTopBar(
              title: 'Party Mode',
              subtitle: 'Card $_round of $_maxRounds · ${current.name}',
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
                      title: 'Party Mode Complete!',
                      subtitle: 'Non-stop party roulette.',
                      accent: widget.game.accent,
                      players: _players,
                      canReplay: true,
                      onReplay: () {
                        for (final p in _players) {
                          p.score = 0;
                        }
                        _round = 1;
                        _idx = 0;
                        _finished = false;
                        _drawCard();
                      },
                      onExit: () => Navigator.of(context).pop(),
                    )
                  : LayoutBuilder(
                      builder: (context, constraints) => SingleChildScrollView(
                        padding: const EdgeInsets.all(20),
                        physics: const BouncingScrollPhysics(),
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            minHeight: (constraints.maxHeight - 40)
                                .clamp(0.0, double.infinity),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  PlayerAvatar(player: current, size: 42),
                                  const SizedBox(width: 10),
                                  Text(
                                    '${current.name}’s Turn',
                                    style: TextStyle(
                                      fontSize: 19,
                                      fontWeight: FontWeight.w700,
                                      color: primary,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 18),
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(26),
                                decoration: BoxDecoration(
                                  color: card,
                                  borderRadius: BorderRadius.circular(26),
                                  border: Border.all(color: border),
                                ),
                                child: Column(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 12, vertical: 5),
                                      decoration: BoxDecoration(
                                        color: widget.game.accent
                                            .withValues(alpha: 0.16),
                                        borderRadius: BorderRadius.circular(99),
                                      ),
                                      child: Text(
                                        _card.kind,
                                        style: TextStyle(
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w800,
                                          letterSpacing: 0.8,
                                          color: widget.game.accent,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 16),
                                    Text(
                                      _card.text,
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        fontSize: 21,
                                        height: 1.35,
                                        fontWeight: FontWeight.w700,
                                        color: primary,
                                      ),
                                    ),
                                    const SizedBox(height: 10),
                                    Text(
                                      'Complete the card or skip!',
                                      style: TextStyle(
                                          fontSize: 13, color: secondary),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 18),
                              Row(
                                children: [
                                  Expanded(
                                    child: GlassButton.custom(
                                      onTap: () => _next(0),
                                      height: 52,
                                      shape: LokalTheme.btnShape,
                                      style: GlassButtonStyle.filled,
                                      tintColor: LokalTheme.orange,
                                      child: const Text(
                                        'Skip (0)',
                                        style: TextStyle(
                                          fontWeight: FontWeight.w600,
                                          color: LokalTheme.orange,
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: GlassButton.custom(
                                      onTap: () => _next(1),
                                      height: 52,
                                      shape: LokalTheme.btnShape,
                                      style: GlassButtonStyle.prominent,
                                      tintColor: widget.game.accent,
                                      child: const Text(
                                        'Done! (+1)',
                                        style: TextStyle(
                                          fontWeight: FontWeight.w600,
                                          color: CupertinoColors.white,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
