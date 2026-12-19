import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import '../models/player.dart';
import 'lan_protocol.dart';

typedef ClientActionHandler = void Function(
    String playerId, String action, Map<String, dynamic> payload);

class LanHost {
  final String code;
  final String gameId;
  final String gameTitle;
  final int maxPlayers;
  bool isPublic;
  bool inGame = false;
  final String hostName;

  HttpServer? _server;
  RawDatagramSocket? _udp;
  Timer? _beaconTimer;
  final Map<String, WebSocket> _sockets = {};
  final Map<String, Player> _players = {};

  int get wsPort => _server?.port ?? LanProtocol.defaultWsPort;
  String localIp = '127.0.0.1';

  VoidCallback? onPlayersChanged;
  ClientActionHandler? onClientAction;
  VoidCallback? onError;

  LanHost({
    required this.code,
    required this.gameId,
    required this.gameTitle,
    required this.maxPlayers,
    required this.isPublic,
    required this.hostName,
    required Player hostPlayer,
  }) {
    _players[hostPlayer.id] = hostPlayer;
  }

  List<Player> get players => _players.values.toList();

  Future<void> start() async {
    final net = await LanNetworkHelper.inspect();
    localIp = net.localIp.isNotEmpty ? net.localIp : '127.0.0.1';

    // Try default port first, fallback to ephemeral port if occupied
    try {
      _server = await HttpServer.bind(
        InternetAddress.anyIPv4,
        LanProtocol.defaultWsPort,
        shared: true,
      );
    } catch (_) {
      _server = await HttpServer.bind(InternetAddress.anyIPv4, 0);
    }

    _server!.listen(_handleHttpRequest, onError: (_) => onError?.call());

    // Bind UDP discovery socket (shared so multiple sockets don't conflict)
    try {
      _udp = await RawDatagramSocket.bind(
        InternetAddress.anyIPv4,
        LanProtocol.discoveryPort,
        reuseAddress: true,
      );
      _udp!.broadcastEnabled = true;
      _udp!.listen(_handleUdpEvent, onError: (_) {});
    } catch (_) {
      // Fallback: UDP discovery unavailable (direct IP still works)
    }

    _sendBeacon();
    _beaconTimer = Timer.periodic(
      const Duration(milliseconds: 1400),
      (_) => _sendBeacon(),
    );
  }

  void setPublic(bool value) {
    isPublic = value;
    _sendBeacon();
  }

  void setInGame(bool value) {
    inGame = value;
    _sendBeacon();
  }

  void updatePlayer(Player p) {
    _players[p.id] = p;
    broadcastLobby();
  }

  void replacePlayers(List<Player> list) {
    final prev = Map<String, Player>.from(_players);
    _players.clear();
    for (final p in list) {
      _players[p.id] = p.copyWith(
        isConnected: p.isHost || _sockets.containsKey(p.id) || (prev[p.id]?.isConnected ?? true),
      );
    }
    broadcastLobby();
  }

  Future<void> _handleHttpRequest(HttpRequest request) async {
    if (request.uri.path == '/info') {
      request.response.headers.contentType = ContentType.json;
      request.response.write(jsonEncode({
        'magic': LanProtocol.magic,
        'code': code,
        'gameId': gameId,
        'gameTitle': gameTitle,
        'hostName': hostName,
        'wsPort': wsPort,
        'playerCount': _players.length,
        'maxPlayers': maxPlayers,
        'isPublic': isPublic,
        'inGame': inGame,
      }));
      await request.response.close();
      return;
    }

    if (request.uri.path != '/ws' || !WebSocketTransformer.isUpgradeRequest(request)) {
      request.response.statusCode = HttpStatus.notFound;
      await request.response.close();
      return;
    }

    final ws = await WebSocketTransformer.upgrade(request);
    String? boundPlayerId;

    ws.listen(
      (raw) {
        try {
          final map = jsonDecode(raw.toString()) as Map<String, dynamic>;
          final type = map['type']?.toString() ?? '';

          if (type == 'join') {
            final reqCode = LanProtocol.normalizeCode(map['code']?.toString() ?? '');
            if (reqCode != code) {
              ws.add(jsonEncode({
                'type': 'error',
                'message': 'Room code mismatch for this game.',
              }));
              ws.close();
              return;
            }
            if (_players.length >= maxPlayers && !_players.containsKey(map['id'])) {
              ws.add(jsonEncode({
                'type': 'error',
                'message': 'This room is already full.',
              }));
              ws.close();
              return;
            }
            final pid = map['id']?.toString() ?? '';
            if (pid.isEmpty) return;
            boundPlayerId = pid;
            _sockets[pid] = ws;
            final existing = _players[pid];
            _players[pid] = Player(
              id: pid,
              name: (map['name']?.toString() ?? 'Player').trim().isEmpty
                  ? 'Player'
                  : map['name'].toString().trim(),
              colorIndex: (map['colorIndex'] as num?)?.toInt() ?? 0,
              isHost: false,
              isConnected: true,
              score: existing?.score ?? 0,
              lives: existing?.lives ?? 3,
              isAlive: existing?.isAlive ?? true,
            );
            ws.add(jsonEncode({
              'type': 'joined',
              'code': code,
              'gameId': gameId,
              'gameTitle': gameTitle,
              'isPublic': isPublic,
              'inGame': inGame,
            }));
            broadcastLobby();
            onPlayersChanged?.call();
          } else if (type == 'action' && boundPlayerId != null) {
            final action = map['action']?.toString() ?? '';
            final payload = (map['payload'] as Map?)?.cast<String, dynamic>() ?? {};
            onClientAction?.call(boundPlayerId!, action, payload);
          } else if (type == 'leave' && boundPlayerId != null) {
            _removePlayer(boundPlayerId!);
            boundPlayerId = null;
          }
        } catch (_) {}
      },
      onDone: () {
        if (boundPlayerId != null) {
          _handleDisconnect(boundPlayerId!);
        }
      },
      onError: (_) {
        if (boundPlayerId != null) {
          _handleDisconnect(boundPlayerId!);
        }
      },
    );
  }

  void _handleDisconnect(String playerId) {
    _sockets.remove(playerId);
    final p = _players[playerId];
    if (p == null) return;
    if (!inGame) {
      _players.remove(playerId);
    } else {
      _players[playerId] = p.copyWith(isConnected: false);
    }
    broadcastLobby();
    onPlayersChanged?.call();
  }

  void _removePlayer(String playerId) {
    _sockets.remove(playerId);
    _players.remove(playerId);
    broadcastLobby();
    onPlayersChanged?.call();
  }

  void kickPlayer(String playerId) {
    final ws = _sockets.remove(playerId);
    if (ws != null) {
      try {
        ws.add(jsonEncode({'type': 'kicked', 'message': 'Removed by host.'}));
        ws.close();
      } catch (_) {}
    }
    _players.remove(playerId);
    broadcastLobby();
    onPlayersChanged?.call();
  }

  void broadcastLobby() {
    _broadcast({
      'type': 'lobby_update',
      'code': code,
      'gameId': gameId,
      'gameTitle': gameTitle,
      'isPublic': isPublic,
      'inGame': inGame,
      'players': players.map((p) => p.toJson()).toList(),
    });
    _sendBeacon();
  }

  void broadcastGameStart(Map<String, dynamic> settings) {
    inGame = true;
    _broadcast({
      'type': 'game_start',
      'gameId': gameId,
      'settings': settings,
      'players': players.map((p) => p.toJson()).toList(),
    });
    _sendBeacon();
  }

  void broadcastGameState(
    Map<String, dynamic> publicState, {
    Map<String, Map<String, dynamic>>? privateByPlayerId,
  }) {
    for (final entry in _sockets.entries) {
      final pid = entry.key;
      final ws = entry.value;
      try {
        ws.add(jsonEncode({
          'type': 'game_state',
          'publicState': publicState,
          'privateState': privateByPlayerId?[pid] ?? {},
          'players': players.map((p) => p.toJson()).toList(),
        }));
      } catch (_) {}
    }
  }

  void broadcastReturnToLobby() {
    inGame = false;
    _broadcast({
      'type': 'return_lobby',
      'players': players.map((p) => p.toJson()).toList(),
    });
    _sendBeacon();
  }

  void broadcastReplay(int replaySeed) {
    inGame = true;
    _broadcast({
      'type': 'game_replay',
      'seed': replaySeed,
      'players': players.map((p) => p.toJson()).toList(),
    });
  }

  void _broadcast(Map<String, dynamic> msg) {
    final encoded = jsonEncode(msg);
    for (final ws in _sockets.values.toList()) {
      try {
        ws.add(encoded);
      } catch (_) {}
    }
  }

  void _handleUdpEvent(RawSocketEvent event) {
    if (event != RawSocketEvent.read || _udp == null) return;
    final dg = _udp!.receive();
    if (dg == null) return;
    try {
      final msg = jsonDecode(utf8.decode(dg.data)) as Map<String, dynamic>;
      if (msg['magic'] != LanProtocol.magic) return;
      final type = msg['type']?.toString() ?? '';
      if (type == 'lookup') {
        final targetCode = LanProtocol.normalizeCode(msg['code']?.toString() ?? '');
        if (targetCode == code) {
          final reply = utf8.encode(jsonEncode({
            ..._announcementJson(),
            'type': 'match',
            'hostIp': localIp,
          }));
          _udp?.send(reply, dg.address, dg.port);
        }
      }
    } catch (_) {}
  }

  Map<String, dynamic> _announcementJson() => {
        'magic': LanProtocol.magic,
        'type': 'announce',
        'code': code,
        'gameId': gameId,
        'gameTitle': gameTitle,
        'hostName': hostName,
        'wsPort': wsPort,
        'playerCount': _players.length,
        'maxPlayers': maxPlayers,
        'isPublic': isPublic,
        'inGame': inGame,
      };

  void _sendBeacon() async {
    if (!isPublic || _udp == null) return;
    try {
      final net = await LanNetworkHelper.inspect();
      final data = utf8.encode(jsonEncode({
        ..._announcementJson(),
        'hostIp': net.localIp.isNotEmpty ? net.localIp : localIp,
      }));
      final targets = net.broadcastTargets.isNotEmpty
          ? net.broadcastTargets
          : [InternetAddress('255.255.255.255')];
      for (final target in targets) {
        try {
          _udp!.send(data, target, LanProtocol.discoveryPort);
        } catch (_) {}
      }
    } catch (_) {}
  }

  Future<void> closeRoom() async {
    _beaconTimer?.cancel();
    _beaconTimer = null;
    _broadcast({
      'type': 'room_closed',
      'message': 'Host closed the room.',
    });
    for (final ws in _sockets.values.toList()) {
      try {
        await ws.close();
      } catch (_) {}
    }
    _sockets.clear();
    _udp?.close();
    _udp = null;
    await _server?.close(force: true);
    _server = null;
  }
}
