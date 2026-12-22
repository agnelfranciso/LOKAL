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

class MirrorMirrorGameScreen extends StatefulWidget {
  final GameInfo game;
  final List<Player> players;
  final UserPrefs prefs;

  const MirrorMirrorGameScreen({
    super.key,
    required this.game,
    required this.players,
    required this.prefs,
  });

  @override
  State<MirrorMirrorGameScreen> createState() => _MirrorMirrorGameScreenState();
}

class _MirrorMirrorGameScreenState extends State<MirrorMirrorGameScreen> {
  final _rng = Random();
  late List<Player> _players;
  String _category = 'Poses';
  int _roundDuration = 12;
  int _secondsLeft = 12;
  Timer? _timer;
  String _prompt = '';
  int _idx = 0;

  @override
  void initState() {
    super.initState();
    _players = widget.players.map((p) => p.copyWith()).toList();
    _nextPrompt();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _nextPrompt() {
    _timer?.cancel();
    final list = ClassicsData.mirrorCategories[_category]!;
    _prompt = list[_rng.nextInt(list.length)];
    _secondsLeft = _roundDuration;
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      if (_secondsLeft > 0) {
        setState(() => _secondsLeft--);
      } else {
        _timer?.cancel();
        if (widget.prefs.hapticsEnabled) HapticFeedback.heavyImpact();
      }
    });
    setState(() {});
  }

  void _openGear() {
    GlassModalSheet.show(
      context: context,
      surfaceStyle: GlassSurfaceStyle.solid,
      initialState: GlassSheetState.half,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (sheetCtx, setSheet) {
            final primary = LokalTheme.primaryText(sheetCtx);
            return InheritedGlassSurfaceStyle(
              surfaceStyle: GlassSurfaceStyle.solid,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Mirror Mirror Settings',
                        style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: primary)),
                    const SizedBox(height: 14),
                    Text('Round Timer: ${_roundDuration}s',
                        style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: primary)),
                    GlassSlider(
                      value: _roundDuration.toDouble(),
                      min: 5,
                      max: 30,
                      divisions: 5,
                      onChanged: (v) {
                        setSheet(() => _roundDuration = v.round());
                        setState(() {});
                      },
                    ),
                    const SizedBox(height: 12),
                    Text('Category',
                        style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: primary)),
                    const SizedBox(height: 8),
                    GlassSegmentedControl(
                      segments: [
                        for (final k in ClassicsData.mirrorCategories.keys)
                          GlassSegment(label: k),
                      ],
                      selectedIndex: ClassicsData.mirrorCategories.keys
                          .toList()
                          .indexOf(_category),
                      onSegmentSelected: (i) {
                        final key = ClassicsData.mirrorCategories.keys.elementAt(i);
                        setSheet(() => _category = key);
                        _nextPrompt();
                      },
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
    final card = LokalTheme.card(context);
    final leader = _players[_idx % _players.length];

    return CupertinoPageScaffold(
      backgroundColor: LokalTheme.bg(context),
      child: SafeArea(
        child: Column(
          children: [
            GameTopBar(
              title: 'Mirror Mirror',
              subtitle: '$_category · Leader: ${leader.name}',
              accent: widget.game.accent,
              onClose: () => Navigator.of(context).pop(),
              actions: [
                GlassIconButton(
                  icon: Icon(CupertinoIcons.gear, size: 18, color: primary),
                  onPressed: _openGear,
                ),
                const SizedBox(width: 8),
                GlassIconButton(
                  icon: Icon(CupertinoIcons.question_circle, size: 18, color: primary),
                  onPressed: () => showGameRulesSheet(context, widget.game),
                ),
              ],
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    PlayerAvatar(player: leader, size: 58),
                    const SizedBox(height: 8),
                    Text('${leader.name} Leads — Everyone Mirrors!',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: secondary)),
                    const Spacer(),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(28),
                      decoration: BoxDecoration(
                        color: card,
                        borderRadius: BorderRadius.circular(26),
                        border: Border.all(
                            color: widget.game.accent.withValues(alpha: 0.45)),
                      ),
                      child: Column(
                        children: [
                          Text(
                            '${_secondsLeft}s',
                            style: TextStyle(
                              fontSize: 38,
                              fontWeight: FontWeight.w700,
                              color: _secondsLeft <= 3 ? LokalTheme.red : widget.game.accent,
                            ),
                          ),
                          const SizedBox(height: 14),
                          Text(
                            _prompt,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                                fontSize: 28, fontWeight: FontWeight.w700, color: primary),
                          ),
                        ],
                      ),
                    ),
                    const Spacer(),
                    GlassButton.custom(
                      onTap: () {
                        _idx = (_idx + 1) % _players.length;
                        _nextPrompt();
                      },
                      width: double.infinity,
                      height: 54,
                      shape: LokalTheme.btnShape,
                      style: GlassButtonStyle.prominent,
                      tintColor: widget.game.accent,
                      child: const Text('Next Mirror Prompt',
                          style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: CupertinoColors.white)),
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
