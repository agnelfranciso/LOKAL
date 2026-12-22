import 'package:flutter/cupertino.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import '../models/app_prefs.dart';
import '../models/game_catalog.dart';
import '../models/player.dart';
import '../services/lan_session.dart';
import 'classics/activity_game.dart';
import 'classics/charades_game.dart';
import 'classics/comedy_god_game.dart';
import 'classics/dont_say_same_game.dart';
import 'classics/fake_story_game.dart';
import 'classics/fast_money_game.dart';
import 'classics/go_big_game.dart';
import 'classics/mirror_mirror_game.dart';
import 'classics/steady_hands_game.dart';
import 'classics/tabuu_game.dart';
import 'classics/ten_tangle_game.dart';
import 'classics/tilt_it_game.dart';
import 'classics/twit_game.dart';
import 'classics/unique_answers_game.dart';
import 'classics/who_am_i_game.dart';
import 'classics/wrong_answers_only_game.dart';
import 'deduction/fact_impostor_game.dart';
import 'deduction/fake_it_game.dart';
import 'deduction/impostor_game.dart';
import 'deduction/murder_game.dart';
import 'deduction/spy_game.dart';
import 'deduction/werewolf_game.dart';
import 'party/chosen_one_game.dart';
import 'party/hot_bomb_game.dart';
import 'party/how_long_can_you_go_game.dart';
import 'party/know_your_friend_game.dart';
import 'party/letterburg_game.dart';
import 'party/majority_rules_game.dart';
import 'party/on_a_scale_game.dart';
import 'party/party_mode_game.dart';
import 'party/prompt_deck_games.dart';
import 'party/reverse_singing_game.dart';
import 'party/secret_suitcase_game.dart';
import 'party/touchdown_game.dart';
import 'party/twenty_challenge_game.dart';
import 'party/who_wrote_that_game.dart';

class GameLauncher {
  static void launchPassAndPlay({
    required BuildContext context,
    required GameInfo game,
    required List<Player> players,
    required UserPrefs prefs,
    required ValueChanged<UserPrefs> onUpdatePrefs,
  }) {
    Navigator.of(context, rootNavigator: true).push(
      CupertinoPageRoute(
        builder: (_) => _buildScreen(
          game: game,
          players: players,
          prefs: prefs,
          onUpdatePrefs: onUpdatePrefs,
          lanSession: null,
        ),
      ),
    );
  }

  static Widget buildLanScreen({
    required GameInfo game,
    required UserPrefs prefs,
    required ValueChanged<UserPrefs> onUpdatePrefs,
    required LanSession lanSession,
  }) {
    return AnimatedBuilder(
      animation: lanSession,
      builder: (ctx, __) => PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) async {
          if (didPop) return;
          final isHost = lanSession.isHost;
          var confirmed = false;
          await showGlassConfirmationDialog(
            context: ctx,
            title: isHost ? 'Close LAN Room?' : 'Leave LAN Room?',
            message: isHost
                ? 'Leaving will immediately close the LAN server and disconnect all players.'
                : 'Are you sure you want to leave this LAN room?',
            actions: [
              GlassConfirmationDialogAction(
                label: isHost ? 'Close Room' : 'Leave Room',
                isDestructive: isHost,
                isPrimary: !isHost,
                onPressed: () => confirmed = true,
              ),
            ],
          );
          if (!confirmed || !ctx.mounted) return;
          await lanSession.leaveOrClose();
          if (ctx.mounted) Navigator.of(ctx).pop();
        },
        child: _buildScreen(
          game: game,
          players: lanSession.players,
          prefs: prefs,
          onUpdatePrefs: onUpdatePrefs,
          lanSession: lanSession,
        ),
      ),
    );
  }

  static Widget _buildScreen({
    required GameInfo game,
    required List<Player> players,
    required UserPrefs prefs,
    required ValueChanged<UserPrefs> onUpdatePrefs,
    required LanSession? lanSession,
  }) {
    return switch (game.id) {
      // Social Deduction
      'impostor' => ImpostorGameScreen(
          game: game, players: players, prefs: prefs, lanSession: lanSession),
      'timer_impostor' => ImpostorGameScreen(
          game: game,
          players: players,
          prefs: prefs,
          lanSession: lanSession,
          forceTimerMode: true),
      'werewolf' => WerewolfGameScreen(
          game: game, players: players, prefs: prefs, lanSession: lanSession),
      'spy' => SpyGameScreen(
          game: game, players: players, prefs: prefs, lanSession: lanSession),
      'murder' => MurderGameScreen(
          game: game, players: players, prefs: prefs, lanSession: lanSession),
      'fake_it' => FakeItGameScreen(
          game: game, players: players, prefs: prefs, lanSession: lanSession),
      'fact_impostor' => FactImpostorGameScreen(
          game: game, players: players, prefs: prefs, lanSession: lanSession),

      // Party & Group
      'hot_bomb' ||
      'hot_bomb_duel' =>
        HotBombGameScreen(game: game, players: players, prefs: prefs),
      'letterburg' =>
        LetterburgGameScreen(game: game, players: players, prefs: prefs),
      'twenty_challenge' => TwentyChallengeGameScreen(
          game: game, players: players, prefs: prefs, lanSession: lanSession),
      'touchdown' =>
        TouchdownGameScreen(game: game, players: players, prefs: prefs),
      'secret_suitcase' => SecretSuitcaseGameScreen(
          game: game, players: players, prefs: prefs, lanSession: lanSession),
      'reverse_singing' =>
        ReverseSingingGameScreen(game: game, players: players, prefs: prefs),
      'chosen_one' => ChosenOneGameScreen(
          game: game, players: players, prefs: prefs, lanSession: lanSession),
      'on_a_scale' => OnAScaleGameScreen(
          game: game, players: players, prefs: prefs, lanSession: lanSession),
      'party_mode' =>
        PartyModeGameScreen(game: game, players: players, prefs: prefs),
      'majority_rules' => MajorityRulesGameScreen(
          game: game, players: players, prefs: prefs, lanSession: lanSession!),
      'know_your_friend' =>
        KnowYourFriendGameScreen(game: game, players: players, prefs: prefs),
      'who_wrote_that' => WhoWroteThatGameScreen(
          game: game, players: players, prefs: prefs, lanSession: lanSession!),
      'how_long_can_you_go' => HowLongCanYouGoGameScreen(
          game: game, players: players, prefs: prefs, lanSession: lanSession!),

      // Game Night Classics
      'tilt_it' => TiltItGameScreen(game: game, players: players, prefs: prefs),
      'charades' =>
        CharadesGameScreen(game: game, players: players, prefs: prefs),
      'who_am_i' => WhoAmIGameScreen(
          game: game, players: players, prefs: prefs, lanSession: lanSession),
      'wrong_answers_only' =>
        WrongAnswersOnlyGameScreen(game: game, players: players, prefs: prefs),
      'ten_tangle' => TenTangleGameScreen(
          game: game, players: players, prefs: prefs, lanSession: lanSession),
      'comedy_god' => ComedyGodGameScreen(
          game: game, players: players, prefs: prefs, lanSession: lanSession!),
      'fast_money' =>
        FastMoneyGameScreen(game: game, players: players, prefs: prefs),
      'go_big' => GoBigGameScreen(
          game: game, players: players, prefs: prefs, lanSession: lanSession),
      'fake_story' => FakeStoryGameScreen(
          game: game, players: players, prefs: prefs, lanSession: lanSession),
      'mirror_mirror' =>
        MirrorMirrorGameScreen(game: game, players: players, prefs: prefs),
      'dont_say_same' => DontSaySameGameScreen(
          game: game, players: players, prefs: prefs, lanSession: lanSession),
      'tabuu' => TabuuGameScreen(game: game, players: players, prefs: prefs),
      'activity' =>
        ActivityGameScreen(game: game, players: players, prefs: prefs),
      'twit' => TwitGameScreen(
          game: game, players: players, prefs: prefs, lanSession: lanSession),
      'steady_hands' =>
        SteadyHandsGameScreen(game: game, players: players, prefs: prefs),
      'unique_answers' => UniqueAnswersGameScreen(
          game: game, players: players, prefs: prefs, lanSession: lanSession!),

      // Prompt & Deck Games (Party + Date Night)
      _ => PromptDeckGameScreen(
          game: game,
          players: players,
          prefs: prefs,
          onUpdatePrefs: onUpdatePrefs,
          lanSession: lanSession,
        ),
    };
  }
}
