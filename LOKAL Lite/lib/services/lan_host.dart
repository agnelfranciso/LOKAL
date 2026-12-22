import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import '../models/player.dart';
import 'lan_protocol.dart';
import 'lan_secure_channel.dart';

typedef ClientActionHandler = void Function(
    String playerId, String action, Map<String, dynamic> payload);

class LanHost {
  String code;
  final String gameId;
  final String gameTitle;
  final int maxPlayers;
  bool isPublic;
  bool inGame = false;
  String hostName;
  String hostPlayerId;

  HttpServer? _server;
  RawDatagramSocket? _udp;
  Timer? _beaconTimer;
  final Map<String, WebSocket> _sockets = {};
  final Map<WebSocket, LanSecureChannel> _channels = {};
  final Map<WebSocket, Future<void>> _messageQueues = {};
  final Map<WebSocket, Timer> _handshakeTimers = {};
  final Map<String, Player> _players = {};
  final Map<String, String> _bannedPlayers = {};
  Map<String, dynamic>? _lastPublicState;
  Map<String, Map<String, dynamic>> _lastPrivateByPlayerId = {};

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
  }) : hostPlayerId = hostPlayer.id {
    _players[hostPlayer.id] = hostPlayer;
  }

  List<Player> get players => _players.values.toList();

  List<Map<String, String>> get bannedPlayers => _bannedPlayers.entries
      .map((e) => {'id': e.key, 'name': e.value})
      .toList();

  String? promoteNextHost(String departingPlayerId) {
    if (inGame) {
      final departing = _players[departingPlayerId];
      if (departing != null) {
        _players[departingPlayerId] =
            departing.copyWith(isHost: false, isConnected: false);
      }
    } else {
      _players.remove(departingPlayerId);
    }
    String? nextHostId;
    for (final player in _players.values) {
      if (player.id != departingPlayerId &&
          player.isConnected &&
          _sockets.containsKey(player.id)) {
        nextHostId = player.id;
        break;
      }
    }
    if (nextHostId == null) {
      hostPlayerId = '';
      hostName = '';
      broadcastLobby();
      onPlayersChanged?.call();
      return null;
    }
    hostPlayerId = nextHostId;
    hostName = _players[nextHostId]!.name;
    for (final entry in _players.entries.toList()) {
      _players[entry.key] = entry.value.copyWith(
        isHost: entry.key == hostPlayerId,
      );
    }
    broadcastLobby();
    onPlayersChanged?.call();
    return nextHostId;
  }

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
    if (isPublic == value) return;
    isPublic = value;
    if (!value) {
      code = LanProtocol.generateRoomCode(isPublic: false);
    }
    _sendBeacon();
    broadcastLobby();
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
        isConnected: p.isHost ||
            _sockets.containsKey(p.id) ||
            (prev[p.id]?.isConnected ?? true),
      );
    }
    broadcastLobby();
  }

  Future<void> _handleHttpRequest(HttpRequest request) async {
    if (request.method == 'GET' && request.uri.path == '/info') {
      request.response.headers.contentType = ContentType.json;
      request.response.headers.set(HttpHeaders.cacheControlHeader, 'no-store');
      request.response.write(jsonEncode({
        'magic': LanProtocol.magic,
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

    if (request.uri.path != '/ws' ||
        !WebSocketTransformer.isUpgradeRequest(request)) {
      request.response.statusCode = HttpStatus.notFound;
      await request.response.close();
      return;
    }
    if (_handshakeTimers.length >= maxPlayers * 2 + 4) {
      request.response.statusCode = HttpStatus.serviceUnavailable;
      await request.response.close();
      return;
    }

    final ws = await WebSocketTransformer.upgrade(request);
    final hostNonce = LanSecureChannel.randomBytes(32);
    ws.add(jsonEncode({
      'type': 'challenge',
      'nonce': LanSecureChannel.encodeBytes(hostNonce),
    }));
    _handshakeTimers[ws] = Timer(const Duration(seconds: 8), () {
      if (!_channels.containsKey(ws)) ws.close();
    });
    String? boundPlayerId;
    LanSecureChannel? channel;

    ws.listen(
      (raw) {
        final previous = _messageQueues[ws] ?? Future<void>.value();
        _messageQueues[ws] = previous.then((_) async {
          final map = jsonDecode(raw.toString()) as Map<String, dynamic>;
          if (channel == null) {
            if (map['type'] != 'authenticate') {
              ws.close();
              return;
            }
            final clientNonce = LanSecureChannel.decodeBytes(
              map['clientNonce']?.toString() ?? '',
            );
            channel = await LanSecureChannel.derive(
              code: code,
              hostNonce: hostNonce,
              clientNonce: clientNonce,
              isHost: true,
            );
            if (!await channel!.verifyProof(
              'client',
              map['proof']?.toString() ?? '',
            )) {
              ws.close();
              return;
            }
            await _sendRaw(ws, {
              'type': 'authenticated',
              'proof': await channel!.createProof('host'),
            });
            return;
          }

          final message = await channel!.open(map);
          if (message == null) {
            ws.close();
            return;
          }
          final type = message['type']?.toString() ?? '';
          if (type == 'join') {
            final pid = message['id']?.toString() ?? '';
            if (pid.isEmpty || pid.length > 64) {
              await _send(ws, channel!, {
                'type': 'error',
                'message': 'Invalid player identity.',
              });
              await ws.close();
              return;
            }
            if (_bannedPlayers.containsKey(pid)) {
              await _send(ws, channel!, {
                'type': 'error',
                'code': 'BANNED',
                'message': 'You are banned from this room by the host.',
              });
              await ws.close();
              return;
            }
            final existing = _players[pid];
            if (existing != null) {
              if (existing.isHost ||
                  (existing.isConnected && _sockets.containsKey(pid))) {
                await _send(ws, channel!, {
                  'type': 'error',
                  'message': 'This player identity is already in use.',
                });
                await ws.close();
                return;
              }
              boundPlayerId = pid;
              _handshakeTimers.remove(ws)?.cancel();
              _sockets[pid] = ws;
              _channels[ws] = channel!;
              _players[pid] = existing.copyWith(isConnected: true);
              await _send(ws, channel!, {
                'type': 'joined',
                'code': code,
                'hostPlayerId': hostPlayerId,
                'gameId': gameId,
                'gameTitle': gameTitle,
                'isPublic': isPublic,
                'inGame': inGame,
              });
              if (inGame && _lastPublicState != null) {
                await _send(ws, channel!, {
                  'type': 'game_state',
                  'publicState': _lastPublicState!,
                  'privateState': _lastPrivateByPlayerId[pid] ?? {},
                  'players': players.map((p) => p.toJson()).toList(),
                });
              }
              broadcastLobby();
              onPlayersChanged?.call();
              return;
            }
            if (inGame) {
              await _send(ws, channel!, {
                'type': 'error',
                'code': 'IN_PROGRESS',
                'message': 'Game already started! Join in the next round.',
              });
              await ws.close();
              return;
            }
            if (_players.length >= maxPlayers) {
              await _send(ws, channel!, {
                'type': 'error',
                'message': 'This room is already full.',
              });
              await ws.close();
              return;
            }
            boundPlayerId = pid;
            _handshakeTimers.remove(ws)?.cancel();
            _sockets[pid] = ws;
            _channels[ws] = channel!;
            final name = (message['name']?.toString() ?? 'Player').trim();
            _players[pid] = Player(
              id: pid,
              name: name.isEmpty
                  ? 'Player'
                  : name.length > 32
                      ? name.substring(0, 32)
                      : name,
              colorIndex:
                  ((message['colorIndex'] as num?)?.toInt() ?? 0).clamp(0, 15),
              isHost: false,
              isConnected: true,
            );
            await _send(ws, channel!, {
              'type': 'joined',
              'code': code,
              'hostPlayerId': hostPlayerId,
              'gameId': gameId,
              'gameTitle': gameTitle,
              'isPublic': isPublic,
              'inGame': inGame,
            });
            broadcastLobby();
            onPlayersChanged?.call();
          } else if (type == 'action' && boundPlayerId != null) {
            final action = message['action']?.toString() ?? '';
            final payload =
                (message['payload'] as Map?)?.cast<String, dynamic>() ?? {};
            onClientAction?.call(boundPlayerId!, action, payload);
          } else if (type == 'leave' && boundPlayerId != null) {
            _removePlayer(boundPlayerId!);
            boundPlayerId = null;
          }
        }).catchError((Object _) {
          ws.close();
        });
      },
      onDone: () {
        _handshakeTimers.remove(ws)?.cancel();
        _channels.remove(ws);
        _messageQueues.remove(ws);
        if (boundPlayerId != null) {
          _handleDisconnect(boundPlayerId!);
        }
      },
      onError: (_) {
        _handshakeTimers.remove(ws)?.cancel();
        _channels.remove(ws);
        _messageQueues.remove(ws);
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
      if (playerId == hostPlayerId) {
        promoteNextHost(playerId);
        return;
      }
    } else {
      _players[playerId] = p.copyWith(isConnected: false);
      if (playerId == hostPlayerId) {
        promoteNextHost(playerId);
        return;
      }
    }
    broadcastLobby();
    onPlayersChanged?.call();
  }

  void _removePlayer(String playerId) {
    _sockets.remove(playerId);
    final existing = _players[playerId];
    if (inGame && existing != null) {
      _players[playerId] = existing.copyWith(isConnected: false);
      broadcastLobby();
      onPlayersChanged?.call();
      return;
    }
    _players.remove(playerId);
    if (!inGame && playerId == hostPlayerId) {
      promoteNextHost(playerId);
      return;
    }
    broadcastLobby();
    onPlayersChanged?.call();
  }

  void kickPlayer(String playerId, {bool ban = false}) {
    final targetName = _players[playerId]?.name ?? 'Player';
    if (ban && playerId.isNotEmpty) {
      _bannedPlayers[playerId] = targetName;
    }
    final ws = _sockets.remove(playerId);
    if (ws != null) {
      final channel = _channels.remove(ws);
      if (channel != null) {
        unawaited(_send(ws, channel, {
          'type': 'kicked',
          'banned': ban,
          'message': ban
              ? 'You were banned from this room by the host.'
              : 'Removed by host.',
        }).whenComplete(ws.close));
      } else {
        unawaited(ws.close());
      }
    }
    _players.remove(playerId);
    broadcastLobby();
    onPlayersChanged?.call();
  }

  void unbanPlayer(String playerId) {
    if (_bannedPlayers.remove(playerId) != null) {
      broadcastLobby();
      onPlayersChanged?.call();
    }
  }

  void broadcastLobby() {
    _broadcast({
      'type': 'lobby_update',
      'code': code,
      'hostPlayerId': hostPlayerId,
      'gameId': gameId,
      'gameTitle': gameTitle,
      'isPublic': isPublic,
      'inGame': inGame,
      'players': players.map((p) => p.toJson()).toList(),
      'bannedPlayers': bannedPlayers,
    });
    _sendBeacon();
  }

  void broadcastGameStart(Map<String, dynamic> settings) {
    inGame = true;
    _lastPublicState = null;
    _lastPrivateByPlayerId = {};
    _broadcast({
      'type': 'game_start',
      'hostPlayerId': hostPlayerId,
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
    _lastPublicState = Map<String, dynamic>.from(publicState);
    _lastPrivateByPlayerId = privateByPlayerId != null
        ? Map<String, Map<String, dynamic>>.from(privateByPlayerId)
        : {};
    for (final entry in _sockets.entries) {
      final pid = entry.key;
      final ws = entry.value;
      try {
        unawaited(_send(ws, _channels[ws]!, {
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
    _lastPublicState = null;
    _lastPrivateByPlayerId = {};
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
    for (final ws in _sockets.values.toList()) {
      final channel = _channels[ws];
      if (channel != null) unawaited(_send(ws, channel, msg));
    }
  }

  void sendMessageToPlayer(String playerId, Map<String, dynamic> message) {
    final ws = _sockets[playerId];
    final channel = ws == null ? null : _channels[ws];
    if (ws != null && channel != null) {
      unawaited(_send(ws, channel, message));
    }
  }

  Future<void> _send(
    WebSocket ws,
    LanSecureChannel channel,
    Map<String, dynamic> message,
  ) async {
    try {
      ws.add(jsonEncode(await channel.seal(message)));
    } catch (_) {
      await ws.close();
    }
  }

  Future<void> _sendRaw(
    WebSocket ws,
    Map<String, dynamic> message,
  ) async {
    ws.add(jsonEncode(message));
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
        final targetCode =
            LanProtocol.normalizeCode(msg['code']?.toString() ?? '');
        if (isPublic && targetCode == code) {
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
        if (_bannedPlayers.isNotEmpty)
          'bannedIds': _bannedPlayers.keys.toList(),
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
    final closingMessage = {
      'type': 'room_closed',
      'message': 'Host closed the room.',
    };
    await Future.wait([
      for (final entry in _sockets.entries)
        if (_channels[entry.value] case final channel?)
          _send(entry.value, channel, closingMessage),
    ]);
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
