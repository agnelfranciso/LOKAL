import 'dart:async';
import 'dart:math';
import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import '../../models/app_prefs.dart';
import '../../models/game_catalog.dart';
import '../../models/player.dart';
import '../../theme/lokal_theme.dart';
import '../../widgets/lokal_widgets.dart';

class ReverseSingingGameScreen extends StatefulWidget {
  final GameInfo game;
  final List<Player> players;
  final UserPrefs prefs;

  const ReverseSingingGameScreen({
    super.key,
    required this.game,
    required this.players,
    required this.prefs,
  });

  @override
  State<ReverseSingingGameScreen> createState() =>
      _ReverseSingingGameScreenState();
}

class _ReverseSingingGameScreenState extends State<ReverseSingingGameScreen> {
  static const _channel = MethodChannel('app.lokal/reverse_audio');
  final _rng = Random();
  late List<Player> _players;
  int _singerIdx = 0;
  int _round = 1;
  int get _maxRounds => _players.length.clamp(2, 6);

  // Phases: record_original -> listen_reversed -> record_mimic -> reveal -> finished
  String _phase = 'record_original';
  bool _isRecording = false;
  bool _isPlaying = false;
  bool _hasOriginal = false;
  bool _hasMimic = false;
  String? _error;
  late String _phrase;
  Timer? _playTimer;

  static const _phrases = [
    'Happy birthday to you',
    'Never gonna give you up',
    'Twinkle twinkle little star',
    'We will rock you',
    'Let it go, let it go',
    'I want it that way',
    'Supercalifragilistic',
    'Banana pancake Tuesday',
    'Dancing in the moonlight',
    'Hello from the other side',
    'Shake it off, shake it off',
    'Party rock is in the house',
  ];

  @override
  void initState() {
    super.initState();
    _players = widget.players.map((p) => p.copyWith()).toList();
    _phrase = _phrases[_rng.nextInt(_phrases.length)];
  }

  @override
  void dispose() {
    _playTimer?.cancel();
    _channel.invokeMethod('stopPlayback').catchError((_) {});
    super.dispose();
  }

  Future<bool> _ensureMic() async {
    try {
      final ok = await _channel.invokeMethod<bool>('requestMicPermission');
      if (ok != true) {
        setState(() => _error = 'Microphone permission is required to record.');
        return false;
      }
      setState(() => _error = null);
      return true;
    } catch (e) {
      setState(() => _error = 'Audio unavailable on this device: $e');
      return false;
    }
  }

  Future<void> _toggleRecord(String slot) async {
    if (_isRecording) {
      try {
        final ms = await _channel.invokeMethod<int>('stopRecording', {'slot': slot}) ?? 0;
        if (widget.prefs.hapticsEnabled) HapticFeedback.mediumImpact();
        setState(() {
          _isRecording = false;
          if (ms > 150) {
            if (slot == 'original') {
              _hasOriginal = true;
              _phase = 'listen_reversed';
            } else {
              _hasMimic = true;
              _phase = 'reveal';
            }
          } else {
            _error = 'Recording was too short — hold or speak for 1–5 seconds.';
          }
        });
      } catch (e) {
        setState(() {
          _isRecording = false;
          _error = 'Failed to stop recording: $e';
        });
      }
    } else {
      if (!await _ensureMic()) return;
      try {
        await _channel.invokeMethod('startRecording', {'slot': slot});
        if (widget.prefs.hapticsEnabled) HapticFeedback.lightImpact();
        setState(() {
          _isRecording = true;
          _error = null;
        });
      } catch (e) {
        setState(() => _error = 'Could not start recording: $e');
      }
    }
  }

  Future<void> _play(String slot, {required bool reversed}) async {
    _playTimer?.cancel();
    try {
      final ms = await _channel.invokeMethod<int>('playAudio', {
            'slot': slot,
            'reversed': reversed,
          }) ??
          0;
      if (ms <= 0) return;
      setState(() => _isPlaying = true);
      _playTimer = Timer(Duration(milliseconds: ms + 120), () {
        if (mounted) setState(() => _isPlaying = false);
      });
    } catch (e) {
      setState(() => _error = 'Playback error: $e');
    }
  }

  void _nextTurn(int mimicPoints) {
    _playTimer?.cancel();
    _channel.invokeMethod('stopPlayback').catchError((_) {});
    final mimicker = _players[(_singerIdx + 1) % _players.length];
    mimicker.score += mimicPoints;
    if (_round >= _maxRounds) {
      setState(() => _phase = 'finished');
      return;
    }
    setState(() {
      _round++;
      _singerIdx = (_singerIdx + 1) % _players.length;
      _phrase = _phrases[_rng.nextInt(_phrases.length)];
      _hasOriginal = false;
      _hasMimic = false;
      _isRecording = false;
      _isPlaying = false;
      _error = null;
      _phase = 'record_original';
    });
  }

  @override
  Widget build(BuildContext context) {
    final primary = LokalTheme.primaryText(context);
    final secondary = LokalTheme.secondaryText(context);
    final card = LokalTheme.card(context);
    final border = LokalTheme.border(context);

    final singer = _players[_singerIdx];
    final mimicker = _players[(_singerIdx + 1) % _players.length];

    return CupertinoPageScaffold(
      backgroundColor: LokalTheme.bg(context),
      child: SafeArea(
        child: Column(
          children: [
            GameTopBar(
              title: 'Reverse Singing',
              subtitle: 'Round $roundLabel · Single Device',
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
              child: _phase == 'finished'
                  ? GameEndView(
                      title: 'Reverse Vocal Legends!',
                      subtitle: 'Funniest & closest backward singers win.',
                      accent: widget.game.accent,
                      players: _players,
                      canReplay: true,
                      onReplay: () {
                        for (final p in _players) {
                          p.score = 0;
                        }
                        setState(() {
                          _round = 1;
                          _singerIdx = 0;
                          _hasOriginal = false;
                          _hasMimic = false;
                          _phase = 'record_original';
                          _phrase = _phrases[_rng.nextInt(_phrases.length)];
                        });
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
                            mainAxisAlignment: MainAxisAlignment.center,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (_error != null) ...[
                                Container(
                                  width: double.infinity,
                                  margin: const EdgeInsets.only(bottom: 14),
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: LokalTheme.red.withValues(alpha: 0.14),
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  child: Text(
                                    _error!,
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                        fontSize: 13, color: LokalTheme.red),
                                  ),
                                ),
                              ],
                              if (_phase == 'record_original')
                                _buildRecordOriginal(
                                    primary, secondary, card, border, singer)
                              else if (_phase == 'listen_reversed')
                                _buildListenAndMimic(
                                    primary, secondary, card, border, mimicker)
                              else
                                _buildReveal(
                                    primary, secondary, card, border, mimicker),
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

  String get roundLabel => '$_round of $_maxRounds';

  Widget _buildRecordOriginal(
    Color primary,
    Color secondary,
    Color card,
    Color border,
    Player singer,
  ) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        PlayerAvatar(player: singer, size: 58),
        const SizedBox(height: 10),
        Text(
          '${singer.name}: Record a Phrase',
          style: TextStyle(
              fontSize: 21, fontWeight: FontWeight.w700, color: primary),
        ),
        const SizedBox(height: 6),
        Text(
          'Sing or speak this clearly (or make up your own)!',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 13.5, color: secondary),
        ),
        const SizedBox(height: 16),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            color: card,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: border),
          ),
          child: Column(
            children: [
              Text(
                '"$_phrase"',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  color: primary,
                ),
              ),
              const SizedBox(height: 10),
              CupertinoButton(
                padding: EdgeInsets.zero,
                onPressed: _isRecording
                    ? null
                    : () => setState(() =>
                        _phrase = _phrases[_rng.nextInt(_phrases.length)]),
                child: Text(
                  'New Phrase',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: widget.game.accent,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        GlassButton.custom(
          onTap: () => _toggleRecord('original'),
          width: double.infinity,
          height: 56,
          shape: LokalTheme.btnShape,
          style: GlassButtonStyle.prominent,
          tintColor: _isRecording ? LokalTheme.red : widget.game.accent,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                _isRecording
                    ? CupertinoIcons.stop_circle_fill
                    : CupertinoIcons.mic_fill,
                color: CupertinoColors.white,
                size: 20,
              ),
              const SizedBox(width: 8),
              Text(
                _isRecording ? 'Stop Recording' : 'Tap to Record Phrase',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: CupertinoColors.white,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildListenAndMimic(
    Color primary,
    Color secondary,
    Color card,
    Color border,
    Player mimicker,
  ) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        PlayerAvatar(player: mimicker, size: 58),
        const SizedBox(height: 10),
        Text(
          '${mimicker.name}: Listen & Mimic Backwards!',
          textAlign: TextAlign.center,
          style: TextStyle(
              fontSize: 20, fontWeight: FontWeight.w700, color: primary),
        ),
        const SizedBox(height: 6),
        Text(
          'Play the reversed clip, then record yourself imitating the exact weird sounds!',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 13.5, color: secondary),
        ),
        const SizedBox(height: 18),
        if (_hasOriginal)
          GlassButton.custom(
            onTap: _isRecording ? () {} : () => _play('original', reversed: true),
            width: double.infinity,
            height: 52,
            shape: LokalTheme.btnShape,
            style: GlassButtonStyle.filled,
            tintColor: widget.game.accent,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  _isPlaying
                      ? CupertinoIcons.speaker_2_fill
                      : CupertinoIcons.backward_fill,
                  color: widget.game.accent,
                  size: 18,
                ),
                const SizedBox(width: 8),
                Text(
                  _isPlaying ? 'Playing Reversed…' : 'Play Reversed Clip',
                  style: TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w600,
                    color: widget.game.accent,
                  ),
                ),
              ],
            ),
          ),
        const SizedBox(height: 12),
        GlassButton.custom(
          onTap: () => _toggleRecord('mimic'),
          width: double.infinity,
          height: 56,
          shape: LokalTheme.btnShape,
          style: GlassButtonStyle.prominent,
          tintColor: _isRecording ? LokalTheme.red : LokalTheme.green,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                _isRecording
                    ? CupertinoIcons.stop_circle_fill
                    : CupertinoIcons.mic_fill,
                color: CupertinoColors.white,
                size: 20,
              ),
              const SizedBox(width: 8),
              Text(
                _isRecording
                    ? 'Stop Imitation Recording'
                    : 'Record Your Imitation',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: CupertinoColors.white,
                ),
              ),
            ],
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
    Player mimicker,
  ) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            color: card,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: border),
          ),
          child: Column(
            children: [
              Text(
                'THE REVEAL',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.8,
                  color: widget.game.accent,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Play ${mimicker.name}’s imitation REVERSED BACK to normal!',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: primary,
                ),
              ),
              const SizedBox(height: 16),
              if (_hasMimic)
                GlassButton.custom(
                  onTap: () => _play('mimic', reversed: true),
                  width: double.infinity,
                  height: 52,
                  shape: LokalTheme.btnShape,
                  style: GlassButtonStyle.prominent,
                  tintColor: widget.game.accent,
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(CupertinoIcons.play_fill,
                          color: CupertinoColors.white, size: 18),
                      SizedBox(width: 8),
                      Text(
                        'Play Imitation Forward!',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: CupertinoColors.white,
                        ),
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: 10),
              GlassButton.custom(
                onTap: () => _play('original', reversed: false),
                width: double.infinity,
                height: 46,
                shape: LokalTheme.btnShape,
                style: GlassButtonStyle.filled,
                tintColor: LokalTheme.blue,
                child: const Text(
                  'Compare With Original',
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w600,
                    color: LokalTheme.blue,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        Row(
          children: [
            Expanded(
              child: GlassButton.custom(
                onTap: () => _nextTurn(0),
                height: 50,
                shape: LokalTheme.btnShape,
                style: GlassButtonStyle.filled,
                tintColor: LokalTheme.orange,
                child: const Text(
                  'Unrecognizable (0)',
                  style: TextStyle(
                      fontWeight: FontWeight.w600, color: LokalTheme.orange),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: GlassButton.custom(
                onTap: () => _nextTurn(1),
                height: 50,
                shape: LokalTheme.btnShape,
                style: GlassButtonStyle.prominent,
                tintColor: LokalTheme.green,
                child: const Text(
                  'Nailed It! (+1)',
                  style: TextStyle(
                      fontWeight: FontWeight.w600, color: CupertinoColors.white),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
