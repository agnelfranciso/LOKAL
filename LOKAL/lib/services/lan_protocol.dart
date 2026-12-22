import 'dart:io';
import 'dart:math';

class LanNetworkStatus {
  final bool hasLocalNetwork;
  final bool isHotspot;
  final String localIp;
  final List<InternetAddress> broadcastTargets;

  const LanNetworkStatus({
    required this.hasLocalNetwork,
    required this.isHotspot,
    required this.localIp,
    required this.broadcastTargets,
  });
}

class LanNetworkHelper {
  static final _cellularRegex =
      RegExp(r'^(rmnet|ccmni|pdp|wwan|ril|cellular)', caseSensitive: false);
  static final _hotspotNameRegex =
      RegExp(r'^(ap\d|swlan|softap|wlan1|bridge)', caseSensitive: false);
  static final _wifiNameRegex =
      RegExp(r'^(wlan|wi-fi|wifi|en\d|eth)', caseSensitive: false);

  static bool isPrivateIpv4(String ip) {
    if (ip.startsWith('192.168.') || ip.startsWith('10.')) return true;
    if (ip.startsWith('172.')) {
      final parts = ip.split('.');
      if (parts.length == 4) {
        final second = int.tryParse(parts[1]) ?? -1;
        return second >= 16 && second <= 31;
      }
    }
    return false;
  }

  static bool _isTypicalHotspotIp(String ip) =>
      ip == '192.168.43.1' ||
      ip == '192.168.137.1' ||
      ip == '172.20.10.1' ||
      ip.startsWith('192.168.43.') ||
      ip.startsWith('172.20.10.');

  static Future<LanNetworkStatus> inspect() async {
    try {
      final ifaces = await NetworkInterface.list(
        type: InternetAddressType.IPv4,
        includeLoopback: false,
      );

      String? bestIp;
      int bestScore = -1;
      bool hotspotDetected = false;
      final bcasts = <String>{'255.255.255.255'};

      for (final iface in ifaces) {
        final name = iface.name;
        if (_cellularRegex.hasMatch(name)) continue;

        for (final addr in iface.addresses) {
          final ip = addr.address;
          if (addr.isLoopback || ip.startsWith('169.254.')) continue;
          if (!isPrivateIpv4(ip)) continue;

          var score = 1;
          if (_wifiNameRegex.hasMatch(name)) score += 10;
          if (ip.startsWith('192.168.')) score += 5;
          if (_hotspotNameRegex.hasMatch(name) || _isTypicalHotspotIp(ip)) {
            score += 15;
            hotspotDetected = true;
          }

          if (score > bestScore) {
            bestScore = score;
            bestIp = ip;
          }

          final parts = ip.split('.');
          if (parts.length == 4) {
            bcasts.add('${parts[0]}.${parts[1]}.${parts[2]}.255');
          }
        }
      }

      if (bestIp == null) {
        return const LanNetworkStatus(
          hasLocalNetwork: false,
          isHotspot: false,
          localIp: '',
          broadcastTargets: [],
        );
      }

      return LanNetworkStatus(
        hasLocalNetwork: true,
        isHotspot: hotspotDetected,
        localIp: bestIp,
        broadcastTargets: bcasts.map(InternetAddress.new).toList(),
      );
    } catch (_) {
      return const LanNetworkStatus(
        hasLocalNetwork: false,
        isHotspot: false,
        localIp: '',
        broadcastTargets: [],
      );
    }
  }
}

class LanProtocol {
  static const int discoveryPort = 45678;
  static const int defaultWsPort = 45679;
  static const String magic = 'LOKAL_V2';

  // Excludes ambiguous chars: 0/O, 1/I/L
  static const _alphabet = 'ABCDEFGHJKMNPQRSTUVWXYZ23456789';

  static String generateRoomCode({bool isPublic = true}) {
    final rng = Random.secure();
    return List.generate(4, (_) => _alphabet[rng.nextInt(_alphabet.length)])
        .join();
  }

  static String normalizeCode(String input) {
    return input.toUpperCase().replaceAll(RegExp(r'[^A-Z0-9]'), '');
  }

  static bool isValidRoomCode(String code) =>
      code.length == 4 && code.split('').every(_alphabet.contains);
}

class RoomAnnouncement {
  final String code;
  final String gameId;
  final String gameTitle;
  final String hostName;
  final String hostIp;
  final int wsPort;
  final int playerCount;
  final int maxPlayers;
  final bool isPublic;
  final bool inGame;
  final List<String> bannedIds;
  final DateTime lastSeen;

  const RoomAnnouncement({
    required this.code,
    required this.gameId,
    required this.gameTitle,
    required this.hostName,
    required this.hostIp,
    required this.wsPort,
    required this.playerCount,
    required this.maxPlayers,
    required this.isPublic,
    required this.inGame,
    this.bannedIds = const [],
    required this.lastSeen,
  });

  Map<String, dynamic> toJson() => {
        'magic': LanProtocol.magic,
        'type': 'announce',
        'code': code,
        'gameId': gameId,
        'gameTitle': gameTitle,
        'hostName': hostName,
        'wsPort': wsPort,
        'playerCount': playerCount,
        'maxPlayers': maxPlayers,
        'isPublic': isPublic,
        'inGame': inGame,
        if (bannedIds.isNotEmpty) 'bannedIds': bannedIds,
      };

  RoomAnnouncement withCode(String roomCode) => RoomAnnouncement(
        code: roomCode,
        gameId: gameId,
        gameTitle: gameTitle,
        hostName: hostName,
        hostIp: hostIp,
        wsPort: wsPort,
        playerCount: playerCount,
        maxPlayers: maxPlayers,
        isPublic: isPublic,
        inGame: inGame,
        bannedIds: bannedIds,
        lastSeen: lastSeen,
      );

  static RoomAnnouncement? fromJson(
      Map<String, dynamic> json, String senderIp) {
    if (json['magic'] != LanProtocol.magic) return null;
    final code = json['code']?.toString() ?? '';
    final gameId = json['gameId']?.toString() ?? '';
    if ((code.isNotEmpty && !LanProtocol.isValidRoomCode(code)) ||
        gameId.isEmpty) {
      return null;
    }
    return RoomAnnouncement(
      code: code,
      gameId: gameId,
      gameTitle: json['gameTitle']?.toString() ?? gameId,
      hostName: json['hostName']?.toString() ?? 'Host',
      hostIp: json['hostIp']?.toString() ?? senderIp,
      wsPort: (json['wsPort'] as num?)?.toInt() ?? LanProtocol.defaultWsPort,
      playerCount: (json['playerCount'] as num?)?.toInt() ?? 1,
      maxPlayers: (json['maxPlayers'] as num?)?.toInt() ?? 12,
      isPublic: json['isPublic'] == true,
      inGame: json['inGame'] == true,
      bannedIds: ((json['bannedIds'] as List?) ?? const [])
          .map((e) => e.toString())
          .toList(),
      lastSeen: DateTime.now(),
    );
  }
}
