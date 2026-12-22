import 'package:flutter/cupertino.dart';
import 'package:lokal_lite/widgets/lite_glass_compat.dart';
import '../games/game_launcher.dart';
import '../games/pass_play_setup.dart';
import '../models/app_prefs.dart';
import '../models/game_catalog.dart';
import '../models/player.dart';
import '../services/lan_protocol.dart';
import '../services/lan_session.dart';
import '../theme/lokal_theme.dart';
import '../widgets/game_icon_badge.dart';
import '../widgets/lokal_widgets.dart';
import 'lan_lobby_screen.dart';

Future<void> showGameDetailSheet({
  required BuildContext context,
  required GameInfo game,
  required UserPrefs prefs,
  required ValueChanged<UserPrefs> onUpdatePrefs,
  required LanSession lanSession,
}) {
  var hostPublic = prefs.defaultLanPublic;
  var hosting = false;
  String? errorMsg;

  return GlassModalSheet.show(
    context: context,
    surfaceStyle: GlassSurfaceStyle.solid,
    initialState: GlassSheetState.half,
    builder: (sheetCtx) {
      return StatefulBuilder(
        builder: (ctx, setSheetState) {
          final primary = LokalTheme.primaryText(ctx);
          final secondary = LokalTheme.secondaryText(ctx);
          final card = LokalTheme.cardElevated(ctx);
          final border = LokalTheme.border(ctx);

          Future<void> startPassAndPlay() async {
            Navigator.of(sheetCtx).pop();
            final players = await Navigator.of(context, rootNavigator: true)
                .push<List<Player>>(
              CupertinoPageRoute(
                builder: (_) => PassPlaySetupScreen(
                  game: game,
                  prefs: prefs,
                  onUpdatePrefs: onUpdatePrefs,
                ),
              ),
            );
            if (players != null && context.mounted) {
              GameLauncher.launchPassAndPlay(
                context: context,
                game: game,
                players: players,
                prefs: prefs,
                onUpdatePrefs: onUpdatePrefs,
              );
            }
          }

          Future<void> startLanHost() async {
            if (hosting) return;
            setSheetState(() {
              hosting = true;
              errorMsg = null;
            });
            try {
              final net = await LanNetworkHelper.inspect();
              if (!net.hasLocalNetwork) {
                setSheetState(() => hosting = false);
                if (sheetCtx.mounted) {
                  await showGlassConfirmationDialog(
                    context: sheetCtx,
                    title: 'Wi-Fi or Hotspot Required',
                    message:
                        'You’re on Mobile Data or offline. Connect to a Wi-Fi network or Personal Hotspot to host a LAN room.',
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
                return;
              }
              if (net.isHotspot && sheetCtx.mounted) {
                var proceed = false;
                await showGlassConfirmationDialog(
                  context: sheetCtx,
                  title: 'Hotspot Detected',
                  message:
                      'You appear to be on a Personal Hotspot. Connect to a normal Wi-Fi network for the best experience, or keep mobile data OFF if friends have trouble discovering.',
                  actions: [
                    GlassConfirmationDialogAction(
                      label: 'Host Anyway',
                      isPrimary: true,
                      onPressed: () => proceed = true,
                    ),
                  ],
                );
                if (!proceed) {
                  setSheetState(() => hosting = false);
                  return;
                }
              }

              final me = Player(
                id: prefs.deviceId,
                name: prefs.playerName,
                colorIndex: prefs.avatarColorIndex,
                isHost: true,
              );
              await lanSession.hostRoom(
                gameId: game.id,
                gameTitle: game.title,
                maxPlayers: game.maxPlayers,
                isPublic: hostPublic,
                hostPlayer: me,
              );
              if (!sheetCtx.mounted || !context.mounted) return;
              Navigator.of(sheetCtx).pop();
              await Navigator.of(context, rootNavigator: true).push(
                CupertinoPageRoute(
                  builder: (_) => LanLobbyScreen(
                    game: game,
                    prefs: prefs,
                    onUpdatePrefs: onUpdatePrefs,
                    lanSession: lanSession,
                  ),
                ),
              );
            } catch (e) {
              setSheetState(() {
                hosting = false;
                errorMsg = 'Could not start LAN server: $e';
              });
            }
          }

          return InheritedGlassSurfaceStyle(
            surfaceStyle: GlassSurfaceStyle.solid,
            child: Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 760),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 22, 20, 32),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Center(
                        child: Container(
                          width: 40,
                          height: 4,
                          margin: const EdgeInsets.only(bottom: 14),
                          decoration: BoxDecoration(
                            color: secondary.withValues(alpha: 0.35),
                            borderRadius: BorderRadius.circular(99),
                          ),
                        ),
                      ),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          GameIconBadge(game: game, size: 54),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  game.category.title.toUpperCase(),
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 0.7,
                                    color: game.accent,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  game.title,
                                  style: TextStyle(
                                    fontSize: 24,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: -0.5,
                                    color: primary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          GlassIconButton(
                            icon: const Icon(CupertinoIcons.xmark, size: 17),
                            onPressed: () => Navigator.of(sheetCtx).pop(),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        game.tagline,
                        style: TextStyle(
                            fontSize: 15, height: 1.35, color: secondary),
                      ),
                      const SizedBox(height: 14),

                      // Quick metadata chips
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          _MetaPill(CupertinoIcons.person_2_fill,
                              game.playerRange, primary, card, border),
                          _MetaPill(
                              CupertinoIcons.clock_fill,
                              '~${game.durationMins} min',
                              primary,
                              card,
                              border),
                          ModeBadge(mode: game.mode),
                        ],
                      ),
                      const SizedBox(height: 18),

                      // Rules
                      Text(
                        'HOW TO PLAY',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.7,
                          color: secondary,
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
                          children: [
                            for (var i = 0; i < game.rules.length; i++) ...[
                              if (i > 0) const SizedBox(height: 10),
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${i + 1}.',
                                    style: TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w700,
                                      color: game.accent,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      game.rules[i],
                                      style: TextStyle(
                                        fontSize: 13.5,
                                        height: 1.35,
                                        color: primary,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),

                      // Action buttons: Pass & Play and/or In-Game LAN Hosting
                      if (game.category == GameCategory.couples) ...[
                        Container(
                          margin: const EdgeInsets.only(bottom: 14),
                          padding: const EdgeInsets.all(13),
                          decoration: BoxDecoration(
                            color: LokalTheme.pink.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: LokalTheme.pink.withValues(alpha: 0.35),
                            ),
                          ),
                          child: Row(
                            children: [
                              const Icon(CupertinoIcons.heart_fill,
                                  size: 18, color: LokalTheme.pink),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  'We highly recommend playing on one device for a better date.',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    height: 1.3,
                                    color: primary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                      if (game.mode.supportsPassAndPlay) ...[
                        GlassButton.custom(
                          onTap: startPassAndPlay,
                          width: double.infinity,
                          height: 52,
                          shape: LokalTheme.btnShape,
                          style: GlassButtonStyle.prominent,
                          tintColor: game.accent,
                          child: const Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(CupertinoIcons.device_phone_portrait,
                                  size: 18, color: CupertinoColors.white),
                              SizedBox(width: 8),
                              Text(
                                'Play on This Phone',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                  color: CupertinoColors.white,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (game.mode.supportsLan) const SizedBox(height: 14),
                      ],

                      if (game.mode.supportsLan) ...[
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
                              Row(
                                children: [
                                  const Icon(CupertinoIcons.wifi,
                                      size: 16, color: LokalTheme.blue),
                                  const SizedBox(width: 8),
                                  Text(
                                    'Host LAN Room (${game.title})',
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                      color: primary,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'Public LAN Room',
                                          style: TextStyle(
                                            fontSize: 15,
                                            fontWeight: FontWeight.w600,
                                            color: primary,
                                          ),
                                        ),
                                        Text(
                                          hostPublic
                                              ? 'Visible in Join tab on this Wi-Fi'
                                              : 'Private · Share the 4-char room code',
                                          style: TextStyle(
                                              fontSize: 12, color: secondary),
                                        ),
                                      ],
                                    ),
                                  ),
                                  GlassSwitch(
                                    value: hostPublic,
                                    onChanged: (v) =>
                                        setSheetState(() => hostPublic = v),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 14),
                              if (errorMsg != null) ...[
                                Text(
                                  errorMsg!,
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    color: LokalTheme.red,
                                  ),
                                ),
                                const SizedBox(height: 8),
                              ],
                              GlassButton.custom(
                                enabled: !hosting,
                                onTap: hosting ? () {} : startLanHost,
                                width: double.infinity,
                                height: 48,
                                shape: LokalTheme.btnShape,
                                style: game.mode == PlayModeSupport.lanOnly
                                    ? GlassButtonStyle.prominent
                                    : GlassButtonStyle.filled,
                                tintColor: LokalTheme.blue,
                                child: hosting
                                    ? const CupertinoActivityIndicator()
                                    : Text(
                                        hostPublic
                                            ? 'Host Public LAN Room'
                                            : 'Host Private LAN Room',
                                        style: TextStyle(
                                          fontSize: 15,
                                          fontWeight: FontWeight.w600,
                                          color: game.mode ==
                                                  PlayModeSupport.lanOnly
                                              ? CupertinoColors.white
                                              : LokalTheme.blue,
                                        ),
                                      ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      );
    },
  );
}

class _MetaPill extends StatelessWidget {
  final IconData icon;
  final String text;
  final Color primary;
  final Color bg;
  final Color border;

  const _MetaPill(this.icon, this.text, this.primary, this.bg, this.border);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: border, width: 0.8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: primary),
          const SizedBox(width: 5),
          Text(
            text,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: primary,
            ),
          ),
        ],
      ),
    );
  }
}
