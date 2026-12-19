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
  bool isPublic = true;
  bool inGame = false;
  String hostIp = '';
  int wsPort = LanProtocol.defaultWsPort;

  List<Player> players = [];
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
  bool get isHost => role == LanRole.host;
  bool get isClient => role == LanRole.client;

  Future<void> hostRoom({
    required String gameId,
    required String gameTitle,
    required int maxPlayers,
    required bool isPublic,
    required Player hostPlayer,
  }) async {
    await leaveOrClose();
    final code = LanProtocol.generateRoomCode();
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
      players = h.players;
      notifyListeners();
    };
    h.onClientAction = (pid, action, payload) {
      onHostReceivedAction?.call(pid, action, payload);
    };
    await h.start();

    role = LanRole.host;
    host = h;
    roomCode = code;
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
    if (!isHost || host == null) return;
    isPublic = publicVisible;
    host!.setPublic(publicVisible);
    notifyListeners();
  }

  void kickPlayer(String playerId) {
    if (!isHost || host == null) return;
    host!.kickPlayer(playerId);
    players = host!.players;
    notifyListeners();
  }

  void startGame(Map<String, dynamic> settings) {
    if (!isHost || host == null) return;
    gameSettings = Map<String, dynamic>.from(settings);
    inGame = true;
    host!.broadcastGameStart(settings);
    notifyListeners();
  }

  void pushState(
    Map<String, dynamic> pub, {
    Map<String, Map<String, dynamic>>? privateByPlayerId,
    Map<String, dynamic>? hostPrivateState,
    List<Player>? updatedPlayers,
  }) {
    if (updatedPlayers != null && host != null) {
      host!.replacePlayers(updatedPlayers);
      players = host!.players;
    }
    publicState = Map<String, dynamic>.from(pub);
    privateState = hostPrivateState ?? {};
    host?.broadcastGameState(pub, privateByPlayerId: privateByPlayerId);
    notifyListeners();
  }

  void triggerReplay() {
    if (!isHost || host == null) return;
    replayCounter++;
    host!.broadcastReplay(replayCounter);
    notifyListeners();
  }

  void returnToLobby() {
    if (!isHost || host == null) return;
    inGame = false;
    publicState = {};
    privateState = {};
    host!.broadcastReturnToLobby();
    notifyListeners();
  }

  Future<void> joinRoom({
    required RoomAnnouncement room,
    required Player me,
  }) async {
    await leaveOrClose();
    final c = LanClient();
    c.onMessage = _handleClientMessage;
    c.onDisconnected = (reason) {
      if (role == LanRole.client) {
        _resetState(reason);
        onRoomEnded?.call(reason);
      }
    };

    await c.connect(
      hostIp: room.hostIp,
      wsPort: room.wsPort,
      code: room.code,
      playerId: me.id,
      playerName: me.name,
      colorIndex: me.colorIndex,
    );

    role = LanRole.client;
    client = c;
    roomCode = room.code;
    gameId = room.gameId;
    gameTitle = room.gameTitle;
    isPublic = room.isPublic;
    hostIp = room.hostIp;
    wsPort = room.wsPort;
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
        gameId = msg['gameId']?.toString() ?? gameId;
        gameTitle = msg['gameTitle']?.toString() ?? gameTitle;
        isPublic = msg['isPublic'] == true;
        inGame = msg['inGame'] == true;
        notifyListeners();
        break;
      case 'lobby_update':
        isPublic = msg['isPublic'] == true;
        inGame = msg['inGame'] == true;
        _updatePlayersFromJson(msg['players']);
        notifyListeners();
        break;
      case 'game_start':
        inGame = true;
        gameSettings = (msg['settings'] as Map?)?.cast<String, dynamic>() ?? {};
        _updatePlayersFromJson(msg['players']);
        publicState = {};
        privateState = {};
        notifyListeners();
        onGameStarted?.call();
        break;
      case 'game_state':
        publicState = (msg['publicState'] as Map?)?.cast<String, dynamic>() ?? {};
        privateState = (msg['privateState'] as Map?)?.cast<String, dynamic>() ?? {};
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
    inGame = false;
    players = [];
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
