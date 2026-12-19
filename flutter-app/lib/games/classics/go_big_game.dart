import 'dart:math';
import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import '../../data/prompts_classics.dart';
import '../../models/app_prefs.dart';
import '../../models/game_catalog.dart';
import '../../models/player.dart';
import '../../services/lan_session.dart';
import '../../theme/lokal_theme.dart';
import '../../widgets/lokal_widgets.dart';

class GoBigGameScreen extends StatefulWidget {
  final GameInfo game;
  final List<Player> players;
  final UserPrefs prefs;
  final LanSession? lanSession;

  const GoBigGameScreen({
    super.key,
    required this.game,
    required this.players,
    required this.prefs,
    this.lanSession,
  });

  @override
  State<GoBigGameScreen> createState() => _GoBigGameScreenState();
}

class _GoBigGameScreenState extends State<GoBigGameScreen> {
  final _rng = Random();
  final TextEditingController _ctrl = TextEditingController();
  late List<Player> _players;
  int _turnIdx = 0;
  int _round = 1;
  final int _maxRounds = 6;
  String _category = '';
  final List<String> _usedAnswers = [];
  int _streak = 0;
  String? _alertMsg;
  bool _finished = false;

  bool get isLan => widget.lanSession != null && widget.lanSession!.isActive;
  bool get isHost => !isLan || widget.lanSession!.isHost;

  @override
  void initState() {
    super.initState();
    _players = widget.players.map((p) => p.copyWith()).toList();
    if (isLan) {
      widget.lanSession!.addListener(_onLan);
      widget.lanSession!.onGameReplayed = _onReplay;
      widget.lanSession!.onRoomEnded = (_) {
        if (mounted) Navigator.of(context).pop();
      };
      if (isHost) {
        widget.lanSession!.onHostReceivedAction = _onClientAction;
        _newCategory();
      }
    } else {
      _newCategory();
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    if (isLan) {
      widget.lanSession!.removeListener(_onLan);
      if (widget.lanSession!.onGameReplayed == _onReplay) {
        widget.lanSession!.onGameReplayed = null;
      }
    }
    super.dispose();
  }

  void _onLan() {
    if (mounted && !isHost) setState(() => _players = widget.lanSession!.players);
  }

  void _onReplay() {
    if (isHost) {
      for (final p in _players) {
        p.score = 0;
      }
      _round = 1;
      _turnIdx = 0;
      _finished = false;
      _newCategory();
    }
  }

  void _onClientAction(String pid, String action, Map<String, dynamic> payload) {
    if (pid != _players[_turnIdx].id) return;
    if (action == 'submit') {
      _submitAnswer(payload['text']?.toString() ?? '');
    } else if (action == 'bank') {
      _bankPoints();
    }
  }

  void _newCategory() {
    _category =
        ClassicsData.goBigCategories[_rng.nextInt(ClassicsData.goBigCategories.length)];
    _usedAnswers.clear();
    _streak = 0;
    _alertMsg = null;
    if (isLan) _syncLan();
    setState(() {});
  }

  void _submitAnswer(String raw) {
    final clean = raw.trim();
    if (clean.isEmpty) return;
    final lower = clean.toLowerCase();
    // Smart duplicate detector!
    if (_usedAnswers.any((a) => a.toLowerCase() == lower)) {
      if (widget.prefs.hapticsEnabled) HapticFeedback.heavyImpact();
      _alertMsg = 'Duplicate! "$clean" was already said — streak lost!';
      _streak = 0;
      _turnIdx = (_turnIdx + 1) % _players.length;
    } else {
      if (widget.prefs.hapticsEnabled) HapticFeedback.lightImpact();
      _usedAnswers.add(clean);
      _streak++;
      _alertMsg = null;
    }
    _ctrl.clear();
    if (isLan) _syncLan();
    setState(() {});
  }

  void _bankPoints() {
    _players[_turnIdx].score += _streak;
    _streak = 0;
    _alertMsg = null;
    if (_round >= _maxRounds) {
      _finished = true;
    } else {
      _round++;
      _turnIdx = (_turnIdx + 1) % _players.length;
      _newCategory();
      return;
    }
    if (isLan) _syncLan();
    setState(() {});
  }

  void _syncLan() {
    if (!isLan || !isHost) return;
    widget.lanSession!.pushState(
      {
        'category': _category,
        'round': _round,
        'turnIdx': _turnIdx,
        'streak': _streak,
        'usedAnswers': _usedAnswers,
        'alertMsg': _alertMsg,
        'finished': _finished,
      },
      updatedPlayers: _players,
    );
  }

  @override
  Widget build(BuildContext context) {
    final primary = LokalTheme.primaryText(context);
    final secondary = LokalTheme.secondaryText(context);
    final card = LokalTheme.card(context);
    final chip = LokalTheme.chip(context);

    final pub = isLan && !isHost ? widget.lanSession!.publicState : null;
    final finished = pub != null ? (pub['finished'] == true) : _finished;
    final category = pub != null ? (pub['category']?.toString() ?? '') : _category;
    final turnIdx = pub != null ? ((pub['turnIdx'] as num?)?.toInt() ?? 0) : _turnIdx;
    final streak = pub != null ? ((pub['streak'] as num?)?.toInt() ?? 0) : _streak;
    final alert = pub != null ? pub['alertMsg']?.toString() : _alertMsg;
    final used = pub != null
        ? ((pub['usedAnswers'] as List?)?.map((e) => e.toString()).toList() ?? [])
        : _usedAnswers;
    final active = _players[turnIdx % _players.length];
    final isMyTurn = !isLan || active.id == widget.prefs.deviceId;

    return CupertinoPageScaffold(
      backgroundColor: LokalTheme.bg(context),
      child: SafeArea(
        child: Column(
          children: [
            GameTopBar(
              title: 'Go Big',
              subtitle: 'Duplicate-Checked Streak Game',
              accent: widget.game.accent,
              onClose: () async {
                if (isLan) await widget.lanSession!.leaveOrClose();
                if (context.mounted) Navigator.of(context).pop();
              },
              actions: [
                GlassIconButton(
                  icon: Icon(CupertinoIcons.question_circle, size: 18, color: primary),
                  onPressed: () => showGameRulesSheet(context, widget.game),
                ),
              ],
            ),
            Expanded(
              child: finished
                  ? GameEndView(
                      title: 'Go Big Champion!',
                      subtitle: 'Boldest streaks banked without duplicates.',
                      accent: widget.game.accent,
                      players: _players,
                      canReplay: isHost,
                      onReplay: () {
                        if (isLan) {
                          widget.lanSession!.triggerReplay();
                        } else {
                          _onReplay();
                        }
                      },
                      onExit: () async {
                        if (isLan) await widget.lanSession!.leaveOrClose();
                        if (mounted) Navigator.of(context).pop();
                      },
                    )
                  : ListView(
                      padding: const EdgeInsets.all(20),
                      children: [
                        Container(
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            color: card,
                            borderRadius: BorderRadius.circular(22),
                            border: Border.all(color: widget.game.accent.withValues(alpha: 0.45)),
                          ),
                          child: Column(
                            children: [
                              Text('${active.name}’s Streak: +$streak pts',
                                  style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w700,
                                      color: widget.game.accent)),
                              const SizedBox(height: 8),
                              Text(category,
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                      fontSize: 22, fontWeight: FontWeight.w700, color: primary)),
                              if (alert != null) ...[
                                const SizedBox(height: 10),
                                Text(alert,
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w600,
                                        color: LokalTheme.red)),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                        if (isMyTurn) ...[
                          Row(
                            children: [
                              Expanded(
                                child: CupertinoTextField(
                                  controller: _ctrl,
                                  placeholder: 'Type unique item…',
                                  style: TextStyle(color: primary),
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 14, vertical: 12),
                                  decoration: BoxDecoration(
                                      color: chip, borderRadius: BorderRadius.circular(14)),
                                  onSubmitted: (v) {
                                    if (isLan && !isHost) {
                                      widget.lanSession!.sendAction('submit', {'text': v});
                                      _ctrl.clear();
                                    } else {
                                      _submitAnswer(v);
                                    }
                                  },
                                ),
                              ),
                              const SizedBox(width: 10),
                              GlassButton.custom(
                                onTap: () {
                                  final v = _ctrl.text;
                                  if (isLan && !isHost) {
                                    widget.lanSession!.sendAction('submit', {'text': v});
                                    _ctrl.clear();
                                  } else {
                                    _submitAnswer(v);
                                  }
                                },
                                width: 76,
                                height: 44,
                                shape: LokalTheme.btnShape,
                                style: GlassButtonStyle.prominent,
                                tintColor: widget.game.accent,
                                child: const Text('Add',
                                    style: TextStyle(
                                        fontWeight: FontWeight.w600,
                                        color: CupertinoColors.white)),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          if (streak > 0)
                            GlassButton.custom(
                              onTap: () {
                                if (isLan && !isHost) {
                                  widget.lanSession!.sendAction('bank', {});
                                } else {
                                  _bankPoints();
                                }
                              },
                              width: double.infinity,
                              height: 48,
                              shape: LokalTheme.btnShape,
                              style: GlassButtonStyle.filled,
                              tintColor: LokalTheme.green,
                              child: Text('Bank +$streak pts & End Turn',
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w600, color: LokalTheme.green)),
                            ),
                        ] else
                          Text('Waiting for ${active.name}…',
                              textAlign: TextAlign.center,
                              style: TextStyle(fontSize: 14, color: secondary)),
                        if (used.isNotEmpty) ...[
                          const SizedBox(height: 20),
                          Text('USED ANSWERS (${used.length})',
                              style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 0.7,
                                  color: secondary)),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              for (final a in used.reversed)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 10, vertical: 6),
                                  decoration: BoxDecoration(
                                    color: chip,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Text(a,
                                      style: TextStyle(fontSize: 13, color: primary)),
                                ),
                            ],
                          ),
                        ],
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
