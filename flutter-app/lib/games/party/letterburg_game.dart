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

class LetterburgGameScreen extends StatefulWidget {
  final GameInfo game;
  final List<Player> players;
  final UserPrefs prefs;

  const LetterburgGameScreen({
    super.key,
    required this.game,
    required this.players,
    required this.prefs,
  });

  @override
  State<LetterburgGameScreen> createState() => _LetterburgGameScreenState();
}

bool hasLetterburgWon(int score) => score >= 5;

class _LetterburgGameScreenState extends State<LetterburgGameScreen> {
  final _rng = Random();
  late List<Player> _players;
  String _letter = 'A';
  String _category = '';
  int _round = 1;
  bool _finished = false;

  @override
  void initState() {
    super.initState();
    _players = widget.players.map((p) => p.copyWith()).toList();
    _nextCard();
  }

  void _nextCard() {
    _letter = PartyData
        .letterburgLetters[_rng.nextInt(PartyData.letterburgLetters.length)];
    _category = PartyData
        .hotBombCategories[_rng.nextInt(PartyData.hotBombCategories.length)];
    setState(() {});
  }

  void _award(Player p) {
    if (widget.prefs.hapticsEnabled) HapticFeedback.selectionClick();
    p.score += 1;
    if (hasLetterburgWon(p.score)) {
      setState(() => _finished = true);
    } else {
      _round++;
      _nextCard();
    }
  }

  void _skip() {
    _round++;
    _nextCard();
  }

  @override
  Widget build(BuildContext context) {
    final primary = LokalTheme.primaryText(context);
    final secondary = LokalTheme.secondaryText(context);
    final card = LokalTheme.card(context);
    final border = LokalTheme.border(context);

    return CupertinoPageScaffold(
      backgroundColor: LokalTheme.bg(context),
      child: SafeArea(
        child: Column(
          children: [
            GameTopBar(
              title: 'Letterburg',
              subtitle: 'First to 5 points · Round $_round',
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
                      title: 'Letterburg Complete!',
                      subtitle: 'First player to 5 points wins.',
                      accent: widget.game.accent,
                      players: _players,
                      canReplay: true,
                      onReplay: () {
                        for (final p in _players) {
                          p.score = 0;
                        }
                        _round = 1;
                        _finished = false;
                        _nextCard();
                      },
                      onExit: () => Navigator.of(context).pop(),
                    )
                  : ListView(
                      padding: const EdgeInsets.all(20),
                      children: [
                        Container(
                          padding: const EdgeInsets.all(24),
                          decoration: BoxDecoration(
                            color: card,
                            borderRadius: BorderRadius.circular(24),
                            border: Border.all(
                              color: widget.game.accent.withValues(alpha: 0.45),
                            ),
                          ),
                          child: Column(
                            children: [
                              Container(
                                width: 84,
                                height: 84,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: widget.game.accent
                                      .withValues(alpha: 0.16),
                                  shape: BoxShape.circle,
                                ),
                                child: Text(
                                  _letter,
                                  style: TextStyle(
                                    fontSize: 48,
                                    fontWeight: FontWeight.w700,
                                    color: widget.game.accent,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 14),
                              Text(
                                _category,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.w700,
                                  color: primary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 18),
                        Text(
                          'TAP WHO SHOUTED A VALID WORD FIRST:',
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
                            for (final p in _players)
                              GlassListTile(
                                onTap: () => _award(p),
                                leading: PlayerAvatar(player: p, size: 36),
                                title: Text(p.name,
                                    style: TextStyle(
                                        fontWeight: FontWeight.w600,
                                        color: primary)),
                                trailing: Text('${p.score} pts',
                                    style: TextStyle(
                                        fontWeight: FontWeight.w700,
                                        color: widget.game.accent)),
                              ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        Container(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: border),
                          ),
                          child: CupertinoButton(
                            onPressed: _skip,
                            child: Text('Nobody Got It (Next Card)',
                                style:
                                    TextStyle(color: secondary, fontSize: 14)),
                          ),
                        ),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
