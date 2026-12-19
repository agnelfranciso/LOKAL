import 'package:flutter_test/flutter_test.dart';
import 'package:lokal/models/game_catalog.dart';
import 'package:lokal/services/lan_protocol.dart';

void main() {
  test('GameCatalog contains all 32 Social Gamebox games with unique IDs', () {
    expect(GameCatalog.all.length, 32);
    final ids = GameCatalog.all.map((g) => g.id).toSet();
    expect(ids.length, 32);
  });

  test('LanProtocol generates valid 4-character alphanumeric room codes', () {
    for (var i = 0; i < 20; i++) {
      final code = LanProtocol.generateRoomCode();
      expect(code.length, 4);
      expect(RegExp(r'^[A-Z0-9]{4}$').hasMatch(code), isTrue);
    }
  });
}
