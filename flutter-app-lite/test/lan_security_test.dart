import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lokal_lite/models/player.dart';
import 'package:lokal_lite/services/lan_client.dart';
import 'package:lokal_lite/services/lan_host.dart';
import 'package:lokal_lite/services/lan_protocol.dart';
import 'package:lokal_lite/services/lan_secure_channel.dart';

void main() {
  test('private room info hides its key and rejects duplicate player IDs',
      () async {
    final code = LanProtocol.generateRoomCode(isPublic: false);
    final host = LanHost(
      code: code,
      gameId: 'impostor',
      gameTitle: 'Impostor',
      maxPlayers: 4,
      isPublic: false,
      hostName: 'Host',
      hostPlayer: Player(id: 'host-player', name: 'Host', isHost: true),
    );
    await host.start();

    try {
      final httpClient = HttpClient();
      final request = await httpClient.getUrl(
        Uri(
          scheme: 'http',
          host: InternetAddress.loopbackIPv4.address,
          port: host.wsPort,
          path: '/info',
        ),
      );
      final response = await request.close();
      final info =
          jsonDecode(await response.transform(utf8.decoder).join()) as Map;
      httpClient.close(force: true);
      expect(info.containsKey('code'), isFalse);

      final client = LanClient();
      await expectLater(
        client.connect(
          hostIp: InternetAddress.loopbackIPv4.address,
          wsPort: host.wsPort,
          code: code,
          playerId: 'host-player',
          playerName: 'Duplicate',
          colorIndex: 0,
        ),
        throwsA(isA<StateError>()),
      );
    } finally {
      await host.closeRoom();
    }
  });

  test('LAN room key authenticates and encrypts the session channel', () async {
    final hostNonce = LanSecureChannel.randomBytes(32);
    final clientNonce = LanSecureChannel.randomBytes(32);
    final host = await LanSecureChannel.derive(
      code: 'A2C4E6G8HJKMNPQRSTUVWXYZ23',
      hostNonce: hostNonce,
      clientNonce: clientNonce,
      isHost: true,
    );
    final client = await LanSecureChannel.derive(
      code: 'A2C4E6G8HJKMNPQRSTUVWXYZ23',
      hostNonce: hostNonce,
      clientNonce: clientNonce,
      isHost: false,
    );

    expect(await host.verifyProof('client', await client.createProof('client')),
        isTrue);
    expect(await client.verifyProof('host', await host.createProof('host')),
        isTrue);

    const secretMessage = 'private game state';
    final envelope = await client.seal({'state': secretMessage});
    expect(envelope.toString(), isNot(contains(secretMessage)));
    expect(await host.open(envelope), {'state': secretMessage});
    expect(await host.open(envelope), isNull);

    final tampered = await client.seal({'state': secretMessage});
    tampered['ciphertext'] = 'AAAA';
    expect(await host.open(tampered), isNull);
  });

  test('LAN room proof rejects an incorrect room key', () async {
    final hostNonce = LanSecureChannel.randomBytes(32);
    final clientNonce = LanSecureChannel.randomBytes(32);
    final host = await LanSecureChannel.derive(
      code: 'A2C4E6G8HJKMNPQRSTUVWXYZ23',
      hostNonce: hostNonce,
      clientNonce: clientNonce,
      isHost: true,
    );
    final client = await LanSecureChannel.derive(
      code: 'B2C4E6G8HJKMNPQRSTUVWXYZ23',
      hostNonce: hostNonce,
      clientNonce: clientNonce,
      isHost: false,
    );

    expect(await host.verifyProof('client', await client.createProof('client')),
        isFalse);
  });
}
