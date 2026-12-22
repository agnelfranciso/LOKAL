import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'lan_protocol.dart';
import 'lan_secure_channel.dart';

typedef LanMessageHandler = void Function(Map<String, dynamic> message);

class LanClient {
  RawDatagramSocket? _discoverySocket;
  WebSocket? _ws;
  LanSecureChannel? _secureChannel;
  Future<void> _incomingQueue = Future<void>.value();
  Timer? _pruneTimer;
  final Map<String, RoomAnnouncement> _rooms = {};
  String? localDeviceId;

  void Function(List<RoomAnnouncement> rooms)? onRoomsUpdated;
  LanMessageHandler? onMessage;
  void Function(String reason)? onDisconnected;

  List<RoomAnnouncement> get publicRooms =>
      _rooms.values.toList()..sort((a, b) => b.lastSeen.compareTo(a.lastSeen));

  Future<void> startDiscovery() async {
    stopDiscovery();
    try {
      _discoverySocket = await RawDatagramSocket.bind(
        InternetAddress.anyIPv4,
        LanProtocol.discoveryPort,
        reuseAddress: true,
      );
      _discoverySocket!.broadcastEnabled = true;
      _discoverySocket!.listen((event) {
        if (event != RawSocketEvent.read || _discoverySocket == null) return;
        final dg = _discoverySocket!.receive();
        if (dg == null) return;
        try {
          final json = jsonDecode(utf8.decode(dg.data)) as Map<String, dynamic>;
          if (json['type'] != 'announce') return;
          final room = RoomAnnouncement.fromJson(json, dg.address.address);
          if (room != null) {
            final isBanned = localDeviceId != null &&
                room.bannedIds.contains(localDeviceId);
            final hadMatch = _rooms.values.any(
              (r) => r.hostIp == room.hostIp && r.wsPort == room.wsPort,
            );
            _rooms.removeWhere(
              (_, r) => r.hostIp == room.hostIp && r.wsPort == room.wsPort,
            );
            if (!isBanned && room.isPublic) {
              _rooms[room.code] = room;
              onRoomsUpdated?.call(publicRooms);
            } else if (hadMatch) {
              onRoomsUpdated?.call(publicRooms);
            }
          }
        } catch (_) {}
      }, onError: (_) {});

      _pruneTimer = Timer.periodic(const Duration(seconds: 2), (_) {
        final now = DateTime.now();
        final before = _rooms.length;
        _rooms.removeWhere((_, r) => now.difference(r.lastSeen).inSeconds > 5);
        if (_rooms.length != before) {
          onRoomsUpdated?.call(publicRooms);
        }
      });
    } catch (_) {}
  }

  void stopDiscovery() {
    _pruneTimer?.cancel();
    _pruneTimer = null;
    _discoverySocket?.close();
    _discoverySocket = null;
  }

  Future<RoomAnnouncement?> lookupRoomByCode(
    String rawCode, {
    Duration timeout = const Duration(milliseconds: 2800),
  }) async {
    final code = LanProtocol.normalizeCode(rawCode);
    if (!LanProtocol.isValidRoomCode(code)) return null;

    // If already discovered as public room, return immediately
    if (_rooms.containsKey(code)) {
      return _rooms[code];
    }

    RawDatagramSocket? sock;
    try {
      sock = await RawDatagramSocket.bind(InternetAddress.anyIPv4, 0);
      sock.broadcastEnabled = true;
      final completer = Completer<RoomAnnouncement?>();

      sock.listen((event) {
        if (event != RawSocketEvent.read || sock == null) return;
        final dg = sock.receive();
        if (dg == null) return;
        try {
          final json = jsonDecode(utf8.decode(dg.data)) as Map<String, dynamic>;
          if (json['type'] == 'match' || json['type'] == 'announce') {
            final room = RoomAnnouncement.fromJson(json, dg.address.address);
            if (room != null &&
                room.code == code &&
                !(localDeviceId != null &&
                    room.bannedIds.contains(localDeviceId)) &&
                !completer.isCompleted) {
              completer.complete(room);
            }
          }
        } catch (_) {}
      });

      final payload = utf8.encode(jsonEncode({
        'magic': LanProtocol.magic,
        'type': 'lookup',
        'code': code,
      }));

      final net = await LanNetworkHelper.inspect();
      final targets = net.broadcastTargets.isNotEmpty
          ? net.broadcastTargets
          : <InternetAddress>[InternetAddress('255.255.255.255')];

      void sendLookup() {
        for (final t in targets) {
          try {
            sock?.send(payload, t, LanProtocol.discoveryPort);
          } catch (_) {}
        }
      }

      sendLookup();
      final repeat = Timer.periodic(const Duration(milliseconds: 650), (_) {
        if (!completer.isCompleted) sendLookup();
      });

      final result = await completer.future.timeout(
        timeout,
        onTimeout: () => null,
      );
      repeat.cancel();
      return result;
    } catch (_) {
      return null;
    } finally {
      sock?.close();
    }
  }

  Future<RoomAnnouncement?> fetchInfoFromHostIp(String hostInput) async {
    final httpClient = HttpClient()
      ..connectionTimeout = const Duration(seconds: 3);
    try {
      final clean = hostInput.trim();
      if (clean.isEmpty) return null;
      final parts = clean.split(':');
      if (parts.length > 2) return null;
      final ip = parts.first;
      final port = parts.length > 1
          ? int.tryParse(parts[1]) ?? LanProtocol.defaultWsPort
          : LanProtocol.defaultWsPort;
      final address = InternetAddress.tryParse(ip);
      if (address == null ||
          address.type != InternetAddressType.IPv4 ||
          !LanNetworkHelper.isPrivateIpv4(address.address) ||
          port < 1 ||
          port > 65535) {
        return null;
      }

      final req = await httpClient.getUrl(
        Uri(scheme: 'http', host: address.address, port: port, path: '/info'),
      );
      final res = await req.close().timeout(const Duration(seconds: 3));
      if (res.statusCode != HttpStatus.ok) return null;
      final body = await res.transform(utf8.decoder).join();
      final json = jsonDecode(body) as Map<String, dynamic>;
      return RoomAnnouncement.fromJson(json, ip);
    } catch (_) {
      return null;
    } finally {
      httpClient.close(force: true);
    }
  }

  Future<void> connect({
    required String hostIp,
    required int wsPort,
    required String code,
    required String playerId,
    required String playerName,
    required int colorIndex,
  }) async {
    await disconnect(sendLeave: false);
    final ws = await WebSocket.connect('ws://$hostIp:$wsPort/ws')
        .timeout(const Duration(seconds: 4));
    _ws = ws;
    _secureChannel = null;
    _incomingQueue = Future<void>.value();
    final authenticated = Completer<void>();
    final joined = Completer<void>();
    ws.listen(
      (raw) {
        final previous = _incomingQueue;
        _incomingQueue = previous
            .then((_) => _handleIncoming(
                  ws: ws,
                  raw: raw,
                  roomCode: LanProtocol.normalizeCode(code),
                  playerId: playerId,
                  playerName: playerName,
                  colorIndex: colorIndex,
                  authenticated: authenticated,
                  joined: joined,
                ))
            .catchError((Object error) {
          if (!authenticated.isCompleted) {
            authenticated.completeError(error);
          }
          if (!joined.isCompleted) joined.completeError(error);
          ws.close();
        });
      },
      onDone: () {
        if (!authenticated.isCompleted) {
          authenticated.completeError(
            StateError('Host disconnected during secure setup.'),
          );
        }
        if (!joined.isCompleted) {
          joined.completeError(StateError('Host disconnected before joining.'));
        }
        _ws = null;
        _secureChannel = null;
        onDisconnected?.call('Disconnected from host.');
      },
      onError: (_) {
        if (!authenticated.isCompleted) {
          authenticated.completeError(
            StateError('Secure connection to host failed.'),
          );
        }
        if (!joined.isCompleted) {
          joined.completeError(StateError('Secure connection to host failed.'));
        }
        _ws = null;
        _secureChannel = null;
        onDisconnected?.call('Connection lost.');
      },
    );
    try {
      await authenticated.future.timeout(const Duration(seconds: 5));
      await joined.future.timeout(const Duration(seconds: 5));
    } catch (_) {
      await disconnect(sendLeave: false);
      rethrow;
    }
  }

  Future<void> _handleIncoming({
    required WebSocket ws,
    required dynamic raw,
    required String roomCode,
    required String playerId,
    required String playerName,
    required int colorIndex,
    required Completer<void> authenticated,
    required Completer<void> joined,
  }) async {
    final envelope = jsonDecode(raw.toString()) as Map<String, dynamic>;
    final channel = _secureChannel;
    if (channel == null) {
      if (envelope['type'] != 'challenge') {
        throw const FormatException('Invalid LAN handshake.');
      }
      final hostNonce = LanSecureChannel.decodeBytes(
        envelope['nonce']?.toString() ?? '',
      );
      final clientNonce = LanSecureChannel.randomBytes(32);
      final nextChannel = await LanSecureChannel.derive(
        code: roomCode,
        hostNonce: hostNonce,
        clientNonce: clientNonce,
        isHost: false,
      );
      _secureChannel = nextChannel;
      ws.add(jsonEncode({
        'type': 'authenticate',
        'clientNonce': LanSecureChannel.encodeBytes(clientNonce),
        'proof': await nextChannel.createProof('client'),
      }));
      return;
    }

    if (!authenticated.isCompleted) {
      if (envelope['type'] != 'authenticated' ||
          !await channel.verifyProof(
            'host',
            envelope['proof']?.toString() ?? '',
          )) {
        throw const FormatException(
            'Room code is incorrect or room unavailable.');
      }
      ws.add(jsonEncode(await channel.seal({
        'type': 'join',
        'id': playerId,
        'name': playerName,
        'colorIndex': colorIndex,
      })));
      authenticated.complete();
      return;
    }

    final message = await channel.open(envelope);
    if (message == null) {
      throw const FormatException('Invalid encrypted LAN message.');
    }
    if (message['type'] == 'joined' && !joined.isCompleted) {
      joined.complete();
    } else if (message['type'] == 'error' && !joined.isCompleted) {
      joined.completeError(
        StateError(message['message']?.toString() ?? 'Could not join room.'),
      );
    }
    onMessage?.call(message);
  }

  void sendAction(String action, Map<String, dynamic> payload) {
    final ws = _ws;
    final channel = _secureChannel;
    if (ws == null || channel == null) return;
    unawaited(_sendSecure(ws, channel, {
      'type': 'action',
      'action': action,
      'payload': payload,
    }));
  }

  Future<void> _sendSecure(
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

  Future<void> disconnect({bool sendLeave = true}) async {
    final ws = _ws;
    final channel = _secureChannel;
    _ws = null;
    _secureChannel = null;
    if (ws != null) {
      if (sendLeave && channel != null) {
        await _sendSecure(ws, channel, {'type': 'leave'});
      }
      try {
        await ws.close();
      } catch (_) {}
    }
  }
}
