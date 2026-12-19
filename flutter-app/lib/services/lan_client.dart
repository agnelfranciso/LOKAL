import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'lan_protocol.dart';

typedef LanMessageHandler = void Function(Map<String, dynamic> message);

class LanClient {
  RawDatagramSocket? _discoverySocket;
  WebSocket? _ws;
  Timer? _pruneTimer;
  final Map<String, RoomAnnouncement> _rooms = {};

  void Function(List<RoomAnnouncement> rooms)? onRoomsUpdated;
  LanMessageHandler? onMessage;
  void Function(String reason)? onDisconnected;

  List<RoomAnnouncement> get publicRooms => _rooms.values.toList()
    ..sort((a, b) => b.lastSeen.compareTo(a.lastSeen));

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
          if (room != null && room.isPublic) {
            _rooms[room.code] = room;
            onRoomsUpdated?.call(publicRooms);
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
    if (code.length != 4) return null;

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
            if (room != null && room.code == code && !completer.isCompleted) {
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
    try {
      final clean = hostInput.trim();
      if (clean.isEmpty) return null;
      final parts = clean.split(':');
      final ip = parts.first;
      final port = parts.length > 1
          ? int.tryParse(parts[1]) ?? LanProtocol.defaultWsPort
          : LanProtocol.defaultWsPort;

      final httpClient = HttpClient()..connectionTimeout = const Duration(seconds: 3);
      final req = await httpClient.getUrl(Uri.parse('http://$ip:$port/info'));
      final res = await req.close().timeout(const Duration(seconds: 3));
      final body = await res.transform(utf8.decoder).join();
      httpClient.close();
      final json = jsonDecode(body) as Map<String, dynamic>;
      return RoomAnnouncement.fromJson(json, ip);
    } catch (_) {
      return null;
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

    ws.add(jsonEncode({
      'type': 'join',
      'code': LanProtocol.normalizeCode(code),
      'id': playerId,
      'name': playerName,
      'colorIndex': colorIndex,
    }));

    ws.listen(
      (raw) {
        try {
          final map = jsonDecode(raw.toString()) as Map<String, dynamic>;
          onMessage?.call(map);
        } catch (_) {}
      },
      onDone: () {
        _ws = null;
        onDisconnected?.call('Disconnected from host.');
      },
      onError: (_) {
        _ws = null;
        onDisconnected?.call('Connection lost.');
      },
    );
  }

  void sendAction(String action, Map<String, dynamic> payload) {
    final ws = _ws;
    if (ws == null) return;
    try {
      ws.add(jsonEncode({
        'type': 'action',
        'action': action,
        'payload': payload,
      }));
    } catch (_) {}
  }

  Future<void> disconnect({bool sendLeave = true}) async {
    final ws = _ws;
    _ws = null;
    if (ws != null) {
      if (sendLeave) {
        try {
          ws.add(jsonEncode({'type': 'leave'}));
        } catch (_) {}
      }
      try {
        await ws.close();
      } catch (_) {}
    }
  }
}
