import 'package:lokal/data/prompts_classics.dart';
import 'package:lokal/data/prompts_deduction.dart';
import 'package:lokal/data/prompts_party.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:lokal/games/classics/charades_game.dart';
import 'package:lokal/games/classics/fast_money_game.dart';
import 'package:lokal/models/app_prefs.dart';
import 'package:lokal/games/deduction/impostor_game.dart';
import 'package:lokal/games/deduction/murder_game.dart';
import 'package:lokal/games/deduction/spy_game.dart';
import 'package:lokal/models/game_catalog.dart';
import 'package:lokal/models/player.dart';
import 'package:lokal/services/bug_report_service.dart';
import 'package:lokal/services/lan_host.dart';
import 'package:lokal/services/lan_protocol.dart';
import 'package:lokal/services/lan_session.dart';
import 'package:lokal/services/release_update_service.dart';

void main() {
  test('GitHub bug report drafts fill the repository bug template', () {
    const metadata = BugReportMetadata(
      deviceDetails: 'Manufacturer: Example; Model: Test Phone',
      operatingSystem: 'Android 15 (API 35)',
      appVersion: '1.0.0+1',
    );
    final body = buildBugReportBody(
      metadata: metadata,
      appVariant: 'Full',
      playMode: 'LAN Private',
      familySafe: 'Disabled',
      defaultLanVisibility: 'Private',
      game: 'Spy',
      whatHappened: 'The reveal card is misaligned.',
      steps: 'Join a game and reveal a role.',
      errorDetails: '',
    );
    final uri = buildBugReportUri(
      title: '[Game / UI] Spy',
      body: body,
    );

    expect(uri.host, 'github.com');
    expect(uri.queryParameters['labels'], 'bug');
    expect(uri.queryParameters['title'], '[Game / UI] Spy');
    expect(uri.queryParameters['body'], contains('### Device & Mode'));
    expect(uri.queryParameters['body'], contains('Android 15 (API 35)'));
    expect(uri.queryParameters['body'], contains('### What Happened'));
    expect(uri.queryParameters['body'], contains('### Steps to Reproduce'));
    expect(uri.queryParameters['body'],
        contains('### Error / Stack Trace (if any)'));
  });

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

  test('GameCatalog contains all 51 games with unique IDs', () {
    expect(GameCatalog.all.length, 51);
    final ids = GameCatalog.all.map((g) => g.id).toSet();
    expect(ids.length, 51);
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
      expect(privateKey.length, 4);
      expect(LanProtocol.isValidRoomCode(publicCode), isTrue);
      expect(LanProtocol.isValidRoomCode(privateKey), isTrue);
    }
  });

  test('Release update check accepts only newer stable versions', () {
    expect(isLaterStableVersion('v1.2.0', '1.1.9'), isTrue);
    expect(isLaterStableVersion('1.1.0', '1.1.0'), isFalse);
    expect(isLaterStableVersion('1.0.9', '1.1.0'), isFalse);
    expect(isLaterStableVersion('1.2.0-rc.1', '1.1.0'), isFalse);
  });

  test('GameCatalog.search supports typos, aliases, multi-word & initials', () {
    final typo = GameCatalog.search(GameCatalog.all, 'imposter');
    expect(typo.first.id, 'impostor');

    final aliasWavelength = GameCatalog.search(GameCatalog.all, 'wavelength');
    expect(aliasWavelength.any((g) => g.id == 'on_a_scale'), isTrue);

    final aliasTaboo = GameCatalog.search(GameCatalog.all, 'taboo');
    expect(aliasTaboo.first.id, 'tabuu');

    final multiWord = GameCatalog.search(GameCatalog.all, 'word bluff');
    expect(multiWord.any((g) => g.id == 'impostor'), isTrue);

    final initials = GameCatalog.search(GameCatalog.all, 'kyf');
    expect(initials.any((g) => g.id == 'know_your_friend'), isTrue);
  });

  testWidgets('CharadesGameScreen plays through without null errors', (tester) async {
    final charades = GameCatalog.all.firstWhere((g) => g.id == 'charades');
    final players = [
      Player(id: '1', name: 'Alice', colorIndex: 0),
      Player(id: '2', name: 'Bob', colorIndex: 1),
    ];
    await tester.pumpWidget(
      CupertinoApp(
        builder: (context, child) => LiquidGlassWidgets.wrap(
          child: child ?? const SizedBox.shrink(),
        ),
        home: CharadesGameScreen(
          game: charades,
          players: players,
          prefs: const UserPrefs(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Charades'), findsOneWidget);
    expect(find.text('Pass phone to Alice'), findsOneWidget);
  });
}
