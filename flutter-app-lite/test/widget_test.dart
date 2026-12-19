import 'package:lokal_lite/data/prompts_classics.dart';
import 'package:lokal_lite/data/prompts_deduction.dart';
import 'package:lokal_lite/data/prompts_party.dart';
import 'package:lokal_lite/games/classics/fast_money_game.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokal_lite/games/deduction/impostor_game.dart';
import 'package:lokal_lite/games/deduction/murder_game.dart';
import 'package:lokal_lite/games/deduction/spy_game.dart';
import 'package:lokal_lite/models/game_catalog.dart';
import 'package:lokal_lite/models/player.dart';
import 'package:lokal_lite/services/lan_host.dart';
import 'package:lokal_lite/services/lan_protocol.dart';
import 'package:lokal_lite/services/lan_session.dart';
import 'package:lokal_lite/services/release_update_service.dart';

void main() {
  test('Built-in game prompt pools are substantial and deduplicated', () {
    expect(DeductionData.impostorPairs.length, greaterThanOrEqualTo(100));
    expect(DeductionData.spyLocations.length, greaterThanOrEqualTo(35));
    expect(DeductionData.fakeItPrompts.length, greaterThanOrEqualTo(35));
    expect(DeductionData.factPairs.length, greaterThanOrEqualTo(25));
    expect(PartyData.hotBombCategories.length, greaterThanOrEqualTo(50));
    expect(PartyData.truthsFamily.length, greaterThanOrEqualTo(30));
    expect(PartyData.truthsSpicy.length, greaterThanOrEqualTo(25));
    expect(PartyData.daresFamily.length, greaterThanOrEqualTo(30));
    expect(PartyData.daresSpicy.length, greaterThanOrEqualTo(20));
    expect(PartyData.neverHaveIEverFamily.length, greaterThanOrEqualTo(30));
    expect(PartyData.neverHaveIEverSpicy.length, greaterThanOrEqualTo(20));
    expect(PartyData.mostLikely.length, greaterThanOrEqualTo(40));
    expect(PartyData.wouldYouRather.length, greaterThanOrEqualTo(35));
    expect(PartyData.shareOrShotFamily.length, greaterThanOrEqualTo(25));
    expect(PartyData.shareOrShotSpicy.length, greaterThanOrEqualTo(20));
    expect(PartyData.touchdownCategories.length, greaterThanOrEqualTo(40));
    expect(ClassicsData.whoAmI.toSet().length, ClassicsData.whoAmI.length);
  });

  test('GameCatalog contains all 32 games with unique IDs', () {
    expect(GameCatalog.all.length, 32);
    final ids = GameCatalog.all.map((g) => g.id).toSet();
    expect(ids.length, 32);
  });

  test('Sequential and private-turn games do not offer redundant LAN hosting',
      () {
    for (final id in ['truth_or_dare', 'share_or_shot', 'fast_money']) {
      final game = GameCatalog.byId(id);
      expect(game.mode.supportsPassAndPlay, isTrue);
      expect(game.mode.supportsLan, isFalse);
    }
  });

  test('Fast Money follows two-player survey scoring rules', () {
    final game = GameCatalog.byId('fast_money');
    expect(game.minPlayers, 2);
    expect(game.maxPlayers, 2);

    const question = FastMoneyQuestion('Name something people lose.', {
      'keys': 34,
      'phone': 28,
    });
    expect(scoreFastMoneyAnswer(question, 'My KEYS'), 34);
    expect(scoreFastMoneyAnswer(question, 'Keys!'), 34);
    expect(scoreFastMoneyAnswer(question, 'turns the keys'), 34);
    expect(scoreFastMoneyAnswer(question, 'unknown'), 0);
    expect(
        scoreFastMoneyAnswer(
          const FastMoneyQuestion('Name a color.', {'red': 10}),
          'hundred',
        ),
        0);
    expect(isDuplicateFastMoneyAnswer('  KEYS! ', ['keys']), isTrue);
    expect(isDuplicateFastMoneyAnswer('phone', ['keys']), isFalse);
  });

  test(
      'Impostor final guess requires the full word but ignores case and spaces',
      () {
    expect(isCorrectImpostorGuess('  COFFEE ', 'Coffee'), isTrue);
    expect(isCorrectImpostorGuess('Coffees', 'Coffee'), isFalse);
  });

  test('Spy location guess must match the full location', () {
    expect(isCorrectSpyLocationGuess('  AIRPORT ', 'Airport'), isTrue);
    expect(isCorrectSpyLocationGuess('Airport Lounge', 'Airport'), isFalse);
  });

  test('Murder requires both accusers to identify the murderer', () {
    expect(
      murderPairCaughtMurderer(
        firstTargetId: 'murderer',
        secondTargetId: 'murderer',
        murdererId: 'murderer',
      ),
      isTrue,
    );
    expect(
      murderPairCaughtMurderer(
        firstTargetId: 'civilian',
        secondTargetId: 'civilian',
        murdererId: 'murderer',
      ),
      isFalse,
    );
    expect(
      murderPairCaughtMurderer(
        firstTargetId: 'murderer',
        secondTargetId: 'civilian',
        murdererId: 'murderer',
      ),
      isFalse,
    );
  });

  test('Host replay invokes the local game reset callback', () {
    final session = LanSession()
      ..role = LanRole.host
      ..localPlayerId = 'host'
      ..hostPlayerId = 'host'
      ..host = LanHost(
        code: 'AB12',
        gameId: 'impostor',
        gameTitle: 'Impostor',
        maxPlayers: 4,
        isPublic: false,
        hostName: 'Host',
        hostPlayer: Player(id: 'host', name: 'Host', isHost: true),
      );
    var replayed = 0;
    session.onGameReplayed = () => replayed++;

    session.triggerReplay();

    expect(replayed, 1);
    expect(session.replayCounter, 1);
  });

  test('LanProtocol creates valid public codes and private keys', () {
    for (var i = 0; i < 20; i++) {
      final publicCode = LanProtocol.generateRoomCode(isPublic: true);
      final privateKey = LanProtocol.generateRoomCode(isPublic: false);
      expect(publicCode.length, 4);
      expect(privateKey.length, 24);
      expect(LanProtocol.isValidRoomCode(publicCode), isTrue);
      expect(LanProtocol.isValidRoomCode(privateKey), isTrue);
    }
  });

  test('Release update check accepts only newer stable versions', () {
    expect(isLaterStableVersion('v1.0.2', '1.0.1'), isTrue);
    expect(isLaterStableVersion('1.0.1', '1.0.1'), isFalse);
    expect(isLaterStableVersion('1.0.2-rc.1', '1.0.1'), isFalse);
  });
}
