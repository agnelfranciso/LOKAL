import 'package:flutter/foundation.dart';
import '../models/player.dart';
import 'lan_client.dart';
import 'lan_host.dart';
import 'lan_protocol.dart';

enum LanRole { none, host, client }

class LanSession extends ChangeNotifier {
  LanRole role = LanRole.none;
  LanHost? host;
  LanClient? client;

  String roomCode = '';
  String gameId = '';
  String gameTitle = '';
  String localPlayerId = '';
  String hostPlayerId = '';
  bool isPublic = true;
  bool inGame = false;
  String hostIp = '';
  int wsPort = LanProtocol.defaultWsPort;

  List<Player> players = [];
  List<Map<String, String>> bannedPlayers = [];
  Map<String, dynamic> gameSettings = {};
  Map<String, dynamic> publicState = {};
  Map<String, dynamic> privateState = {};
  String? lastNotice;
  int replayCounter = 0;

  // Callbacks invoked inside active LAN game screens
  ClientActionHandler? onHostReceivedAction;
  VoidCallback? onGameStarted;
  VoidCallback? onGameReplayed;
  void Function(String reason)? onRoomEnded;

  bool get isActive => role != LanRole.none;
  bool get isHost => localPlayerId.isNotEmpty && localPlayerId == hostPlayerId;
  bool get isServer => role == LanRole.host;
  bool get isClient => role == LanRole.client;

  Future<void> hostRoom({
    required String gameId,
    required String gameTitle,
    required int maxPlayers,
    required bool isPublic,
    required Player hostPlayer,
  }) async {
    await leaveOrClose();
    final code = LanProtocol.generateRoomCode(isPublic: isPublic);
    final h = LanHost(
      code: code,
      gameId: gameId,
      gameTitle: gameTitle,
      maxPlayers: maxPlayers,
      isPublic: isPublic,
      hostName: hostPlayer.name,
      hostPlayer: hostPlayer.copyWith(isHost: true),
    );
    h.onPlayersChanged = () {
      if (!identical(host, h)) return;
      players = h.players;
      bannedPlayers = h.bannedPlayers;
      hostPlayerId = h.hostPlayerId;
      roomCode = h.code;
      notifyListeners();
    };
    h.onClientAction = _handleServerAction;
    await h.start();

    role = LanRole.host;
    host = h;
    roomCode = code;
    localPlayerId = hostPlayer.id;
    hostPlayerId = hostPlayer.id;
    this.gameId = gameId;
    this.gameTitle = gameTitle;
    this.isPublic = isPublic;
    inGame = false;
    hostIp = h.localIp;
    wsPort = h.wsPort;
    players = h.players;
    publicState = {};
    privateState = {};
    lastNotice = null;
    notifyListeners();
  }

  void setRoomVisibility(bool publicVisible) {
    if (!isHost) return;
    if (isServer && host != null) {
      isPublic = publicVisible;
      host!.setPublic(publicVisible);
      roomCode = host!.code;
    } else {
      client?.sendAction('host_visibility', {'isPublic': publicVisible});
    }
    notifyListeners();
  }

  void kickPlayer(String playerId, {bool ban = false}) {
    if (!isHost) return;
    if (isServer && host != null) {
      host!.kickPlayer(playerId, ban: ban);
      players = host!.players;
      bannedPlayers = host!.bannedPlayers;
    } else {
      client?.sendAction('host_kick', {'playerId': playerId, 'ban': ban});
    }
    notifyListeners();
  }

  void unbanPlayer(String playerId) {
    if (!isHost) return;
    if (isServer && host != null) {
      host!.unbanPlayer(playerId);
      bannedPlayers = host!.bannedPlayers;
    } else {
      client?.sendAction('host_unban', {'playerId': playerId});
    }
    notifyListeners();
  }

  void startGame(Map<String, dynamic> settings) {
    if (!isHost) return;
    gameSettings = Map<String, dynamic>.from(settings);
    inGame = true;
    if (isServer && host != null) {
      host!.broadcastGameStart(settings);
    } else {
      client?.sendAction('host_start', {'settings': settings});
    }
    notifyListeners();
  }

  void pushState(
    Map<String, dynamic> pub, {
    Map<String, Map<String, dynamic>>? privateByPlayerId,
    Map<String, dynamic>? hostPrivateState,
    List<Player>? updatedPlayers,
  }) {
    if (!isHost) return;
    if (updatedPlayers != null) {
      players = updatedPlayers;
      if (isServer && host != null) {
        host!.replacePlayers(updatedPlayers);
        players = host!.players;
      }
    }
    publicState = Map<String, dynamic>.from(pub);
    privateState = hostPrivateState ?? {};
    if (isServer && host != null) {
      host!.broadcastGameState(pub, privateByPlayerId: privateByPlayerId);
    } else {
      client?.sendAction('host_state', {
        'publicState': pub,
        'privateByPlayerId': privateByPlayerId ?? {},
        'players': updatedPlayers?.map((p) => p.toJson()).toList(),
      });
    }
    notifyListeners();
  }

  void triggerReplay() {
    if (!isHost) return;
    replayCounter++;
    if (isServer && host != null) {
      host!.broadcastReplay(replayCounter);
      onGameReplayed?.call();
    } else {
      client?.sendAction('host_replay', {'seed': replayCounter});
    }
    notifyListeners();
  }

  void returnToLobby() {
    if (!isHost) return;
    inGame = false;
    publicState = {};
    privateState = {};
    if (isServer && host != null) {
      host!.broadcastReturnToLobby();
    } else {
      client?.sendAction('host_return', {});
    }
    notifyListeners();
  }

  bool handoffHostToNextPlayer() {
    if (!isServer || !isHost || inGame || host == null) return false;
    final nextHost = host!.promoteNextHost(localPlayerId);
    if (nextHost == null) return false;
    hostPlayerId = nextHost;
    players = host!.players;
    notifyListeners();
    return true;
  }

  Future<void> joinRoom({
    required RoomAnnouncement room,
    required Player me,
  }) async {
    await leaveOrClose();
    if (!LanProtocol.isValidRoomCode(room.code)) {
      throw const FormatException('Enter the complete room code.');
    }
    final c = LanClient();
    c.onMessage = _handleClientMessage;
    c.onDisconnected = (reason) {
      if (role == LanRole.client) {
        _resetState(reason);
        onRoomEnded?.call(reason);
      }
    };

    try {
      localPlayerId = me.id;
      hostPlayerId = '';
      roomCode = room.code;
      gameId = room.gameId;
      gameTitle = room.gameTitle;
      isPublic = room.isPublic;
      hostIp = room.hostIp;
      wsPort = room.wsPort;
      await c.connect(
        hostIp: room.hostIp,
        wsPort: room.wsPort,
        code: room.code,
        playerId: me.id,
        playerName: me.name,
        colorIndex: me.colorIndex,
      );
    } on StateError catch (e) {
      await c.disconnect(sendLeave: false);
      _resetState(null);
      throw Exception(e.message);
    } on FormatException catch (e) {
      await c.disconnect(sendLeave: false);
      _resetState(null);
      throw Exception(e.message);
    } catch (_) {
      await c.disconnect(sendLeave: false);
      _resetState(null);
      throw Exception(
          'Could not connect to host. Check Wi-Fi or verify the room is still open.');
    }

    role = LanRole.client;
    client = c;
    lastNotice = null;
    notifyListeners();
  }

  void sendAction(String action, Map<String, dynamic> payload) {
    if (isClient) {
      client?.sendAction(action, payload);
    }
  }

  void _handleClientMessage(Map<String, dynamic> msg) {
    final type = msg['type']?.toString() ?? '';
    switch (type) {
      case 'joined':
        roomCode = msg['code']?.toString() ?? roomCode;
        hostPlayerId = msg['hostPlayerId']?.toString() ?? hostPlayerId;
        gameId = msg['gameId']?.toString() ?? gameId;
        gameTitle = msg['gameTitle']?.toString() ?? gameTitle;
        isPublic = msg['isPublic'] == true;
        inGame = msg['inGame'] == true;
        notifyListeners();
        break;
      case 'lobby_update':
        roomCode = msg['code']?.toString() ?? roomCode;
        hostPlayerId = msg['hostPlayerId']?.toString() ?? hostPlayerId;
        isPublic = msg['isPublic'] == true;
        inGame = msg['inGame'] == true;
        _updatePlayersFromJson(msg['players']);
        final rawBanned = msg['bannedPlayers'];
        if (rawBanned is List) {
          bannedPlayers = rawBanned
              .whereType<Map>()
              .map((m) => {
                    'id': m['id']?.toString() ?? '',
                    'name': m['name']?.toString() ?? 'Player',
                  })
              .toList();
        }
        notifyListeners();
        break;
      case 'game_start':
        hostPlayerId = msg['hostPlayerId']?.toString() ?? hostPlayerId;
        inGame = true;
        gameSettings = (msg['settings'] as Map?)?.cast<String, dynamic>() ?? {};
        _updatePlayersFromJson(msg['players']);
        publicState = {};
        privateState = {};
        notifyListeners();
        onGameStarted?.call();
        break;
      case 'game_state':
        publicState =
            (msg['publicState'] as Map?)?.cast<String, dynamic>() ?? {};
        privateState =
            (msg['privateState'] as Map?)?.cast<String, dynamic>() ?? {};
        _updatePlayersFromJson(msg['players']);
        notifyListeners();
        break;
      case 'game_replay':
        replayCounter = (msg['seed'] as num?)?.toInt() ?? replayCounter + 1;
        _updatePlayersFromJson(msg['players']);
        notifyListeners();
        onGameReplayed?.call();
        break;
      case 'return_lobby':
        inGame = false;
        publicState = {};
        privateState = {};
        _updatePlayersFromJson(msg['players']);
        notifyListeners();
        break;
      case 'host_action':
        final playerId = msg['playerId']?.toString() ?? '';
        final action = msg['action']?.toString() ?? '';
        final payload = (msg['payload'] as Map?)?.cast<String, dynamic>() ?? {};
        onHostReceivedAction?.call(playerId, action, payload);
        break;
      case 'room_closed':
      case 'kicked':
      case 'error':
        final reason = msg['message']?.toString() ?? 'Room closed.';
        _resetState(reason);
        onRoomEnded?.call(reason);
        break;
    }
  }

  void _updatePlayersFromJson(dynamic raw) {
    if (raw is List) {
      players = raw
          .whereType<Map>()
          .map((m) => Player.fromJson(m.cast<String, dynamic>()))
          .toList();
    }
  }

  void _handleServerAction(
    String playerId,
    String action,
    Map<String, dynamic> payload,
  ) {
    if (!action.startsWith('host_')) {
      if (isHost) {
        onHostReceivedAction?.call(playerId, action, payload);
      } else {
        host?.sendMessageToPlayer(hostPlayerId, {
          'type': 'host_action',
          'playerId': playerId,
          'action': action,
          'payload': payload,
        });
      }
      return;
    }
    if (playerId != hostPlayerId) return;
    switch (action) {
      case 'host_visibility':
        final value = payload['isPublic'] == true;
        host?.setPublic(value);
        isPublic = value;
        roomCode = host?.code ?? roomCode;
        break;
      case 'host_kick':
        host?.kickPlayer(
          payload['playerId']?.toString() ?? '',
          ban: payload['ban'] == true,
        );
        players = host?.players ?? players;
        bannedPlayers = host?.bannedPlayers ?? bannedPlayers;
        break;
      case 'host_unban':
        host?.unbanPlayer(payload['playerId']?.toString() ?? '');
        bannedPlayers = host?.bannedPlayers ?? bannedPlayers;
        break;
      case 'host_start':
        gameSettings =
            (payload['settings'] as Map?)?.cast<String, dynamic>() ?? {};
        inGame = true;
        host?.broadcastGameStart(gameSettings);
        break;
      case 'host_state':
        final pub =
            (payload['publicState'] as Map?)?.cast<String, dynamic>() ?? {};
        final privateRaw = payload['privateByPlayerId'] as Map? ?? {};
        final privateByPlayer = privateRaw.map(
          (key, value) => MapEntry(
            key.toString(),
            (value as Map?)?.cast<String, dynamic>() ?? <String, dynamic>{},
          ),
        );
        final updatedPlayers = (payload['players'] as List?)
            ?.whereType<Map>()
            .map((p) => Player.fromJson(p.cast<String, dynamic>()))
            .toList();
        if (updatedPlayers != null) {
          host?.replacePlayers(updatedPlayers);
          players = host?.players ?? updatedPlayers;
        }
        publicState = pub;
        host?.broadcastGameState(pub, privateByPlayerId: privateByPlayer);
        break;
      case 'host_replay':
        replayCounter = (payload['seed'] as num?)?.toInt() ?? replayCounter + 1;
        host?.broadcastReplay(replayCounter);
        break;
      case 'host_return':
        inGame = false;
        publicState = {};
        privateState = {};
        host?.broadcastReturnToLobby();
        break;
    }
    notifyListeners();
  }

  Future<void> leaveOrClose() async {
    final oldHost = host;
    final oldClient = client;
    host = null;
    client = null;
    _resetState(null);
    if (oldHost != null) {
      await oldHost.closeRoom();
    }
    if (oldClient != null) {
      await oldClient.disconnect();
    }
  }

  void _resetState(String? notice) {
    role = LanRole.none;
    roomCode = '';
    gameId = '';
    gameTitle = '';
    localPlayerId = '';
    hostPlayerId = '';
    inGame = false;
    players = [];
    bannedPlayers = [];
    gameSettings = {};
    publicState = {};
    privateState = {};
    onHostReceivedAction = null;
    onGameStarted = null;
    onGameReplayed = null;
    lastNotice = notice;
    notifyListeners();
  }
}
