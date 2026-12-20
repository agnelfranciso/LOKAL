import 'dart:convert';
import 'dart:math';
import 'package:shared_preferences/shared_preferences.dart';

class PlayerListGroup {
  final String id;
  final String name;
  final List<String> players;

  const PlayerListGroup({
    required this.id,
    required this.name,
    this.players = const [],
  });

  PlayerListGroup copyWith({
    String? id,
    String? name,
    List<String>? players,
  }) {
    return PlayerListGroup(
      id: id ?? this.id,
      name: name ?? this.name,
      players: players ?? this.players,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'players': players,
      };

  factory PlayerListGroup.fromJson(Map<String, dynamic> json) =>
      PlayerListGroup(
        id: json['id']?.toString() ?? '',
        name: json['name']?.toString() ?? 'List',
        players: (json['players'] as List?)
                ?.map((e) => e.toString())
                .toList() ??
            const [],
      );
}

class UserPrefs {
  final bool onboardingDone;
  final String deviceId;
  final String playerName;
  final int avatarColorIndex;
  final bool isDark;
  final bool familySafe;
  final bool hapticsEnabled;
  final bool reduceMotion;
  final bool defaultLanPublic;
  final int defaultTimerSeconds;
  final int defaultRounds;
  final bool allowSkips;
  final bool autoAdvanceTurns;
  final bool soundEffects;
  final bool largeCardText;
  final bool usePlayerList;
  final bool randomizePlayerList;
  final bool customWordsReplaceBuiltIn;
  final bool showDevFpsBanner;
  final bool devOptionsUnlocked;
  final Map<String, List<String>> customWordLists;
  final List<PlayerListGroup> playerLists;
  final List<String> savedPlayers;
  final List<String> favoriteGameIds;
  final List<String> savedQupidPrompts;

  const UserPrefs({
    this.onboardingDone = false,
    this.deviceId = '',
    this.playerName = 'Player',
    this.avatarColorIndex = 0,
    this.isDark = true,
    this.familySafe = false,
    this.hapticsEnabled = true,
    this.reduceMotion = false,
    this.defaultLanPublic = false,
    this.defaultTimerSeconds = 60,
    this.defaultRounds = 5,
    this.allowSkips = true,
    this.autoAdvanceTurns = true,
    this.soundEffects = true,
    this.largeCardText = false,
    this.usePlayerList = false,
    this.randomizePlayerList = false,
    this.customWordsReplaceBuiltIn = false,
    this.showDevFpsBanner = false,
    this.devOptionsUnlocked = false,
    this.customWordLists = const {},
    this.playerLists = const [],
    this.savedPlayers = const [],
    this.favoriteGameIds = const [],
    this.savedQupidPrompts = const [],
  });

  /// Resolves word/prompt pools by mixing or replacing built-in entries
  /// with any custom entries configured for [gameId].
  List<String> resolveWords(String gameId, List<String> builtIn) {
    final custom = customWordLists[gameId]
            ?.map((e) => e.trim())
            .where((e) => e.isNotEmpty)
            .toList() ??
        const <String>[];
    if (custom.isEmpty) return builtIn;
    if (customWordsReplaceBuiltIn) return custom;
    return [...custom, ...builtIn];
  }

  UserPrefs copyWith({
    bool? onboardingDone,
    String? deviceId,
    String? playerName,
    int? avatarColorIndex,
    bool? isDark,
    bool? familySafe,
    bool? hapticsEnabled,
    bool? reduceMotion,
    bool? defaultLanPublic,
    int? defaultTimerSeconds,
    int? defaultRounds,
    bool? allowSkips,
    bool? autoAdvanceTurns,
    bool? soundEffects,
    bool? largeCardText,
    bool? usePlayerList,
    bool? randomizePlayerList,
    bool? customWordsReplaceBuiltIn,
    bool? showDevFpsBanner,
    bool? devOptionsUnlocked,
    Map<String, List<String>>? customWordLists,
    List<PlayerListGroup>? playerLists,
    List<String>? savedPlayers,
    List<String>? favoriteGameIds,
    List<String>? savedQupidPrompts,
  }) {
    return UserPrefs(
      onboardingDone: onboardingDone ?? this.onboardingDone,
      deviceId: deviceId ?? this.deviceId,
      playerName: playerName ?? this.playerName,
      avatarColorIndex: avatarColorIndex ?? this.avatarColorIndex,
      isDark: isDark ?? this.isDark,
      familySafe: familySafe ?? this.familySafe,
      hapticsEnabled: hapticsEnabled ?? this.hapticsEnabled,
      reduceMotion: reduceMotion ?? this.reduceMotion,
      defaultLanPublic: defaultLanPublic ?? this.defaultLanPublic,
      defaultTimerSeconds: defaultTimerSeconds ?? this.defaultTimerSeconds,
      defaultRounds: defaultRounds ?? this.defaultRounds,
      allowSkips: allowSkips ?? this.allowSkips,
      autoAdvanceTurns: autoAdvanceTurns ?? this.autoAdvanceTurns,
      soundEffects: soundEffects ?? this.soundEffects,
      largeCardText: largeCardText ?? this.largeCardText,
      usePlayerList: usePlayerList ?? this.usePlayerList,
      randomizePlayerList: randomizePlayerList ?? this.randomizePlayerList,
      customWordsReplaceBuiltIn:
          customWordsReplaceBuiltIn ?? this.customWordsReplaceBuiltIn,
      showDevFpsBanner: showDevFpsBanner ?? this.showDevFpsBanner,
      devOptionsUnlocked: devOptionsUnlocked ?? this.devOptionsUnlocked,
      customWordLists: customWordLists ?? this.customWordLists,
      playerLists: playerLists ?? this.playerLists,
      savedPlayers: savedPlayers ?? this.savedPlayers,
      favoriteGameIds: favoriteGameIds ?? this.favoriteGameIds,
      savedQupidPrompts: savedQupidPrompts ?? this.savedQupidPrompts,
    );
  }
}

class PrefsStore {
  final SharedPreferences _sp;
  static const _kOnboarding = 'lokal_onboarding_done';
  static const _kDeviceId = 'lokal_device_id';
  static const _kPlayerName = 'lokal_player_name';
  static const _kAvatarColor = 'lokal_avatar_color';
  static const _kDark = 'lokal_is_dark';
  static const _kFamilySafe = 'lokal_family_safe';
  static const _kHaptics = 'lokal_haptics';
  static const _kReduceMotion = 'lokal_reduce_motion';
  static const _kDefaultLanPublic = 'lokal_default_lan_public';
  static const _kDefaultTimer = 'lokal_default_timer';
  static const _kDefaultRounds = 'lokal_default_rounds';
  static const _kAllowSkips = 'lokal_allow_skips';
  static const _kAutoAdvance = 'lokal_auto_advance';
  static const _kSoundEffects = 'lokal_sound_effects';
  static const _kLargeCardText = 'lokal_large_card_text';
  static const _kUsePlayerList = 'lokal_use_player_list';
  static const _kRandomizePlayerList = 'lokal_randomize_player_list';
  static const _kCustomReplace = 'lokal_custom_replace';
  static const _kDevFpsBanner = 'lokal_dev_fps_banner';
  static const _kDevUnlocked = 'lokal_dev_unlocked';
  static const _kCustomWordLists = 'lokal_custom_word_lists';
  static const _kPlayerLists = 'lokal_player_lists';
  static const _kSavedPlayers = 'lokal_saved_players';
  static const _kFavorites = 'lokal_favorites';
  static const _kQupidBookmarks = 'lokal_qupid_bookmarks';

  PrefsStore(this._sp);

  static String _generateDeviceId() {
    final rng = Random.secure();
    final bytes = List<int>.generate(12, (_) => rng.nextInt(256));
    return base64Url.encode(bytes).replaceAll('=', '');
  }

  UserPrefs load() {
    var deviceId = _sp.getString(_kDeviceId) ?? '';
    if (deviceId.isEmpty) {
      deviceId = _generateDeviceId();
      _sp.setString(_kDeviceId, deviceId);
    }
    var customWords = <String, List<String>>{};
    final rawCustom = _sp.getString(_kCustomWordLists);
    if (rawCustom != null && rawCustom.isNotEmpty) {
      try {
        final decoded = jsonDecode(rawCustom);
        if (decoded is Map) {
          customWords = decoded.map(
            (k, v) => MapEntry(
              k.toString(),
              (v as List?)?.map((e) => e.toString()).toList() ?? const [],
            ),
          );
        }
      } catch (_) {}
    }
    var lists = <PlayerListGroup>[];
    final rawLists = _sp.getString(_kPlayerLists);
    if (rawLists != null && rawLists.isNotEmpty) {
      try {
        final decoded = jsonDecode(rawLists);
        if (decoded is List) {
          lists = decoded
              .whereType<Map>()
              .map((m) => PlayerListGroup.fromJson(m.cast<String, dynamic>()))
              .toList();
        }
      } catch (_) {}
    }
    return UserPrefs(
      onboardingDone: _sp.getBool(_kOnboarding) ?? false,
      deviceId: deviceId,
      playerName: _sp.getString(_kPlayerName) ?? 'Player',
      avatarColorIndex: _sp.getInt(_kAvatarColor) ?? 0,
      isDark: _sp.getBool(_kDark) ?? true,
      familySafe: _sp.getBool(_kFamilySafe) ?? false,
      hapticsEnabled: _sp.getBool(_kHaptics) ?? true,
      reduceMotion: _sp.getBool(_kReduceMotion) ?? false,
      defaultLanPublic: _sp.getBool(_kDefaultLanPublic) ?? false,
      defaultTimerSeconds: _sp.getInt(_kDefaultTimer) ?? 60,
      defaultRounds: _sp.getInt(_kDefaultRounds) ?? 5,
      allowSkips: _sp.getBool(_kAllowSkips) ?? true,
      autoAdvanceTurns: _sp.getBool(_kAutoAdvance) ?? true,
      soundEffects: _sp.getBool(_kSoundEffects) ?? true,
      largeCardText: _sp.getBool(_kLargeCardText) ?? false,
      usePlayerList: _sp.getBool(_kUsePlayerList) ?? false,
      randomizePlayerList: _sp.getBool(_kRandomizePlayerList) ?? false,
      customWordsReplaceBuiltIn: _sp.getBool(_kCustomReplace) ?? false,
      showDevFpsBanner: _sp.getBool(_kDevFpsBanner) ?? false,
      devOptionsUnlocked: _sp.getBool(_kDevUnlocked) ?? false,
      customWordLists: customWords,
      playerLists: lists,
      savedPlayers: _sp.getStringList(_kSavedPlayers) ?? const [],
      favoriteGameIds: _sp.getStringList(_kFavorites) ?? const [],
      savedQupidPrompts: _sp.getStringList(_kQupidBookmarks) ?? const [],
    );
  }

  Future<void> save(UserPrefs prefs) async {
    await _sp.setBool(_kOnboarding, prefs.onboardingDone);
    await _sp.setString(_kDeviceId, prefs.deviceId);
    await _sp.setString(_kPlayerName, prefs.playerName);
    await _sp.setInt(_kAvatarColor, prefs.avatarColorIndex);
    await _sp.setBool(_kDark, prefs.isDark);
    await _sp.setBool(_kFamilySafe, prefs.familySafe);
    await _sp.setBool(_kHaptics, prefs.hapticsEnabled);
    await _sp.setBool(_kReduceMotion, prefs.reduceMotion);
    await _sp.setBool(_kDefaultLanPublic, prefs.defaultLanPublic);
    await _sp.setInt(_kDefaultTimer, prefs.defaultTimerSeconds);
    await _sp.setInt(_kDefaultRounds, prefs.defaultRounds);
    await _sp.setBool(_kAllowSkips, prefs.allowSkips);
    await _sp.setBool(_kAutoAdvance, prefs.autoAdvanceTurns);
    await _sp.setBool(_kSoundEffects, prefs.soundEffects);
    await _sp.setBool(_kLargeCardText, prefs.largeCardText);
    await _sp.setBool(_kUsePlayerList, prefs.usePlayerList);
    await _sp.setBool(_kRandomizePlayerList, prefs.randomizePlayerList);
    await _sp.setBool(_kCustomReplace, prefs.customWordsReplaceBuiltIn);
    await _sp.setBool(_kDevFpsBanner, prefs.showDevFpsBanner);
    await _sp.setBool(_kDevUnlocked, prefs.devOptionsUnlocked);
    await _sp.setString(_kCustomWordLists, jsonEncode(prefs.customWordLists));
    await _sp.setString(
      _kPlayerLists,
      jsonEncode(prefs.playerLists.map((e) => e.toJson()).toList()),
    );
    await _sp.setStringList(_kSavedPlayers, prefs.savedPlayers);
    await _sp.setStringList(_kFavorites, prefs.favoriteGameIds);
    await _sp.setStringList(_kQupidBookmarks, prefs.savedQupidPrompts);
  }
}
