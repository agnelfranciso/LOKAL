import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:lokal_lite/widgets/lite_glass_compat.dart';
import '../models/game_catalog.dart';
import '../models/player.dart';
import '../theme/lokal_theme.dart';

class PlayerAvatar extends StatelessWidget {
  final Player player;
  final double size;

  const PlayerAvatar({
    super.key,
    required this.player,
    this.size = 40,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: player.color.withValues(alpha: 0.2),
        shape: BoxShape.circle,
        border: Border.all(
          color: player.color.withValues(alpha: 0.65),
          width: 1.4,
        ),
      ),
      alignment: Alignment.center,
      child: Text(
        player.initials,
        style: TextStyle(
          fontSize: size * 0.36,
          fontWeight: FontWeight.w700,
          color: player.color,
        ),
      ),
    );
  }
}

class ModeBadge extends StatelessWidget {
  final PlayModeSupport mode;
  final Color? color;

  const ModeBadge({super.key, required this.mode, this.color});

  @override
  Widget build(BuildContext context) {
    final c = color ??
        switch (mode) {
          PlayModeSupport.passAndPlay => LokalTheme.orange,
          PlayModeSupport.lanOnly => LokalTheme.blue,
          PlayModeSupport.both => LokalTheme.green,
        };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: c.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: c.withValues(alpha: 0.32), width: 0.8),
      ),
      child: Text(
        mode.label,
        style: TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.2,
          color: c,
        ),
      ),
    );
  }
}

/// Compact icon-only indicator for card grids:
/// Phone = Single Device, Wi-Fi = LAN Only, Phone + Wi-Fi = Both.
class ModeIcons extends StatelessWidget {
  final PlayModeSupport mode;
  final double size;

  const ModeIcons({
    super.key,
    required this.mode,
    this.size = 14,
  });

  @override
  Widget build(BuildContext context) {
    final muted = LokalTheme.secondaryText(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
      decoration: BoxDecoration(
        color: LokalTheme.chip(context),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (mode.supportsPassAndPlay)
            Icon(
              CupertinoIcons.device_phone_portrait,
              size: size,
              color: muted,
            ),
          if (mode == PlayModeSupport.both) const SizedBox(width: 4),
          if (mode.supportsLan)
            Icon(
              CupertinoIcons.wifi,
              size: size,
              color: LokalTheme.blue,
            ),
        ],
      ),
    );
  }
}

class GameTopBar extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Color accent;
  final VoidCallback onClose;
  final List<Widget> actions;

  const GameTopBar({
    super.key,
    required this.title,
    this.subtitle,
    required this.accent,
    required this.onClose,
    this.actions = const [],
  });

  @override
  Widget build(BuildContext context) {
    final primary = LokalTheme.primaryText(context);
    final secondary = LokalTheme.secondaryText(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
      child: Row(
        children: [
          GlassIconButton(
            icon: Icon(CupertinoIcons.xmark, size: 17, color: primary),
            onPressed: onClose,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.3,
                    color: primary,
                  ),
                ),
                if (subtitle != null)
                  Text(
                    subtitle!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: secondary,
                    ),
                  ),
              ],
            ),
          ),
          ...actions,
        ],
      ),
    );
  }
}

/// Privacy curtain used in Pass & Play games so only the current player sees their secret.
class PassDeviceCurtain extends StatefulWidget {
  final Player player;
  final String instruction;
  final Color accent;
  final Widget revealedContent;
  final String nextButtonLabel;
  final VoidCallback onDone;

  const PassDeviceCurtain({
    super.key,
    required this.player,
    required this.instruction,
    required this.accent,
    required this.revealedContent,
    this.nextButtonLabel = 'Hide & Pass Phone',
    required this.onDone,
  });

  @override
  State<PassDeviceCurtain> createState() => _PassDeviceCurtainState();
}

class _PassDeviceCurtainState extends State<PassDeviceCurtain>
    with SingleTickerProviderStateMixin {
  late final AnimationController _shutterCtrl;
  double _dragFraction = 0.0; // 0 = closed, 1 = fully swiped up
  bool _hasPeeked = false;
  bool _ticked20 = false;

  @override
  void initState() {
    super.initState();
    _shutterCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 280),
    )..addListener(() {
        setState(() {
          _dragFraction = _shutterCtrl.value;
        });
      });
  }

  @override
  void dispose() {
    _shutterCtrl.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant PassDeviceCurtain oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.player.id != widget.player.id) {
      _shutterCtrl.value = 0.0;
      _dragFraction = 0.0;
      _hasPeeked = false;
      _ticked20 = false;
    }
  }

  void _onDragUpdate(DragUpdateDetails details) {
    _shutterCtrl.stop();
    // Dragging up (negative dy) opens the shutter
    final next = (_dragFraction - details.delta.dy / 190.0).clamp(0.0, 1.0);
    if (next >= 0.20 && !_ticked20) {
      HapticFeedback.selectionClick();
      _ticked20 = true;
    }
    if (next >= 0.50 && !_hasPeeked) {
      HapticFeedback.mediumImpact();
      _hasPeeked = true;
    }
    setState(() {
      _dragFraction = next;
      _shutterCtrl.value = next;
    });
  }

  void _onDragEnd([DragEndDetails? _]) {
    _ticked20 = false;
    if (_dragFraction > 0.1) {
      HapticFeedback.lightImpact();
    }
    // Release -> smoothly close the shutter back down
    _shutterCtrl.animateTo(
      0.0,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    final primary = LokalTheme.primaryText(context);
    final secondary = LokalTheme.secondaryText(context);
    final card = LokalTheme.card(context);
    final border = LokalTheme.border(context);

    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        physics: const BouncingScrollPhysics(),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minHeight: (constraints.maxHeight - 40).clamp(0.0, double.infinity),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
          PlayerAvatar(player: widget.player, size: 64),
          const SizedBox(height: 12),
          Text(
            'Pass phone to ${widget.player.name}',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 23,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.5,
              color: primary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            widget.instruction,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 14, color: secondary),
          ),
          const SizedBox(height: 22),

          // Secret Card + Clipped Animated Swipe-Up & Hold Shutter
          ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: SizedBox(
              height: 240,
              width: double.infinity,
              child: Stack(
                clipBehavior: Clip.hardEdge,
                children: [
                  // Underlying Secret Card with subtle accent glow
                  Container(
                    width: double.infinity,
                    height: 240,
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          widget.accent.withValues(alpha: 0.14),
                          card,
                        ],
                      ),
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(
                        color: widget.accent.withValues(alpha: 0.45),
                        width: 1.2,
                      ),
                    ),
                    child: Center(child: widget.revealedContent),
                  ),

                  // Sliding Shutter Cover (clipped cleanly inside the card)
                  Positioned.fill(
                    child: GestureDetector(
                      onVerticalDragUpdate: _onDragUpdate,
                      onVerticalDragEnd: _onDragEnd,
                      onVerticalDragCancel: _onDragEnd,
                      child: Transform.translate(
                        offset: Offset(0, -240 * _dragFraction),
                        child: Container(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [
                                LokalTheme.cardElevated(context),
                                card,
                              ],
                            ),
                            borderRadius: BorderRadius.circular(24),
                            border: Border.all(color: border, width: 1.1),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Spacer(),
                              Icon(
                                CupertinoIcons.chevron_up_circle_fill,
                                size: 42,
                                color: widget.accent,
                              ),
                              const SizedBox(height: 12),
                              Text(
                                'Swipe Up & Hold to Peek',
                                style: TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w700,
                                  color: primary,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Release to close shutter',
                                style:
                                    TextStyle(fontSize: 13, color: secondary),
                              ),
                              const Spacer(),
                              // Tactile grabber pill
                              Container(
                                width: 42,
                                height: 5,
                                margin: const EdgeInsets.only(bottom: 12),
                                decoration: BoxDecoration(
                                  color: secondary.withValues(alpha: 0.45),
                                  borderRadius: BorderRadius.circular(99),
                                ),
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
          ),

          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            height: 52,
            child: _hasPeeked
                ? GlassButton.custom(
                    onTap: () {
                      HapticFeedback.lightImpact();
                      widget.onDone();
                    },
                    width: double.infinity,
                    height: 52,
                    shape: LokalTheme.btnShape,
                    style: GlassButtonStyle.prominent,
                    tintColor: widget.accent,
                    child: Text(
                      widget.nextButtonLabel,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: CupertinoColors.white,
                      ),
                    ),
                  )
                : const SizedBox.shrink(),
          ),
        ],
          ),
        ),
      ),
    );
  }
}

class GameEndView extends StatelessWidget {
  final String title;
  final String subtitle;
  final Color accent;
  final List<Player> players;
  final bool canReplay;
  final VoidCallback? onReplay;
  final VoidCallback onExit;
  final String exitLabel;

  const GameEndView({
    super.key,
    required this.title,
    required this.subtitle,
    required this.accent,
    required this.players,
    required this.canReplay,
    this.onReplay,
    required this.onExit,
    this.exitLabel = 'Done',
  });

  @override
  Widget build(BuildContext context) {
    final sorted = List<Player>.from(players)
      ..sort((a, b) => b.score.compareTo(a.score));
    final primary = LokalTheme.primaryText(context);
    final secondary = LokalTheme.secondaryText(context);
    final card = LokalTheme.card(context);
    final border = LokalTheme.border(context);

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
      child: Column(
        children: [
          Container(
            width: 68,
            height: 68,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.16),
              shape: BoxShape.circle,
            ),
            child: Icon(CupertinoIcons.rosette, size: 34, color: accent),
          ),
          const SizedBox(height: 14),
          Text(
            title,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.5,
              color: primary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 15, color: secondary),
          ),
          const SizedBox(height: 22),
          Container(
            decoration: BoxDecoration(
              color: card,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: border, width: 0.8),
            ),
            child: Column(
              children: [
                for (var i = 0; i < sorted.length; i++) ...[
                  if (i > 0)
                    Container(
                        height: 0.6,
                        color: border,
                        margin: const EdgeInsets.only(left: 64)),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 12),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 24,
                          child: Text(
                            '#${i + 1}',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: i == 0 ? accent : secondary,
                            ),
                          ),
                        ),
                        PlayerAvatar(player: sorted[i], size: 36),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            sorted[i].name,
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: primary,
                            ),
                          ),
                        ),
                        Text(
                          '${sorted[i].score} pts',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: i == 0 ? accent : primary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 24),
          if (canReplay && onReplay != null) ...[
            GlassButton.custom(
              onTap: onReplay!,
              width: double.infinity,
              height: 52,
              shape: LokalTheme.btnShape,
              style: GlassButtonStyle.prominent,
              tintColor: accent,
              child: const Text(
                'Replay Game',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: CupertinoColors.white,
                ),
              ),
            ),
            const SizedBox(height: 10),
          ] else if (!canReplay) ...[
            Text(
              'Waiting for host to replay or close the room…',
              style: TextStyle(fontSize: 13, color: secondary),
            ),
            const SizedBox(height: 12),
          ],
          GlassButton.custom(
            onTap: onExit,
            width: double.infinity,
            height: 48,
            shape: LokalTheme.btnShape,
            child: Text(
              exitLabel,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: primary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

void showGameRulesSheet(BuildContext context, GameInfo game) {
  final faqs = <({String q, String a})>[
    (
      q: 'Does this need internet or mobile data?',
      a: 'No. LOKAL runs 100% offline. Single-device games need zero connection, and LAN games work over local Wi-Fi or a Personal Hotspot.',
    ),
    if (game.mode.supportsLan)
      (
        q: 'How do friends join my LAN room?',
        a: 'Share the room code shown in your lobby. Public rooms also appear automatically in the Join tab on the same Wi-Fi.',
      ),
    if (game.mode.supportsLan)
      (
        q: 'Can we switch games inside the same room?',
        a: 'Each room is dedicated to ${game.title}. You can Replay ${game.title} as many times as you want, and join a new code when switching games.',
      ),
    if (game.category == GameCategory.deduction)
      (
        q: 'How do we keep roles secret on one phone?',
        a: 'Swipe up and hold the shutter card to peek at your secret role/word. Release your finger and the shutter closes automatically before passing.',
      ),
    if (game.id == 'tilt_it')
      (
        q: 'What if motion tilt doesn’t trigger on a table?',
        a: 'You can always use the large Got It and Skip buttons at the bottom of the screen.',
      ),
  ];

  GlassModalSheet.show(
    context: context,
    surfaceStyle: GlassSurfaceStyle.solid,
    initialState: GlassSheetState.half,
    builder: (ctx) {
      final primary = LokalTheme.primaryText(ctx);
      final secondary = LokalTheme.secondaryText(ctx);
      final card = LokalTheme.cardElevated(ctx);
      final border = LokalTheme.border(ctx);

      return InheritedGlassSurfaceStyle(
        surfaceStyle: GlassSurfaceStyle.solid,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: game.accent.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(game.icon, color: game.accent, size: 20),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          game.title,
                          style: TextStyle(
                            fontSize: 21,
                            fontWeight: FontWeight.w700,
                            color: primary,
                          ),
                        ),
                        Text(
                          '${game.playerRange} · ~${game.durationMins} min · ${game.mode.label}',
                          style: TextStyle(fontSize: 12.5, color: secondary),
                        ),
                      ],
                    ),
                  ),
                  GlassIconButton(
                    icon: const Icon(CupertinoIcons.xmark, size: 17),
                    onPressed: () => Navigator.of(ctx).pop(),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                'THE BASICS',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.7,
                  color: game.accent,
                ),
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: card,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: border, width: 0.8),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      game.tagline,
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w600,
                        color: primary,
                      ),
                    ),
                    const SizedBox(height: 12),
                    for (var i = 0; i < game.rules.length; i++) ...[
                      if (i > 0) const SizedBox(height: 10),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 22,
                            height: 22,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: game.accent.withValues(alpha: 0.16),
                              shape: BoxShape.circle,
                            ),
                            child: Text(
                              '${i + 1}',
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: game.accent,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              game.rules[i],
                              style: TextStyle(
                                fontSize: 14,
                                height: 1.38,
                                color: secondary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 12),
              GlassButton.custom(
                onTap: () {
                  final url =
                      'https://lokal-party.vercel.app/games/${game.id}';
                  Clipboard.setData(ClipboardData(text: url));
                  showGlassConfirmationDialog(
                    context: ctx,
                    title: 'Detailed How to Play',
                    message:
                        'Copied full game guide link to clipboard:\n$url',
                    showCancelButton: false,
                    actions: [
                      GlassConfirmationDialogAction(
                        label: 'Got It',
                        isPrimary: true,
                        onPressed: () {},
                      ),
                    ],
                  );
                },
                width: double.infinity,
                height: 40,
                shape: LokalTheme.btnShape,
                style: GlassButtonStyle.filled,
                tintColor: game.accent,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      CupertinoIcons.globe,
                      size: 15,
                      color: game.accent,
                    ),
                    const SizedBox(width: 7),
                    Text(
                      'Detailed How to Play',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: game.accent,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Icon(
                      CupertinoIcons.arrow_up_right,
                      size: 13,
                      color: game.accent,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              Text(
                'FAQ',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.7,
                  color: secondary,
                ),
              ),
              const SizedBox(height: 8),
              for (final item in faqs)
                Container(
                  width: double.infinity,
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: card,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: border, width: 0.8),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.q,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: primary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        item.a,
                        style: TextStyle(
                          fontSize: 13.5,
                          height: 1.35,
                          color: secondary,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      );
    },
  );
}
