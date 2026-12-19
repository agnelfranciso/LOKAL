import 'package:flutter/cupertino.dart';
import '../theme/lokal_theme.dart';

class Player {
  final String id;
  final String name;
  final int colorIndex;
  final bool isHost;
  final bool isConnected;
  int score;
  int lives;
  bool isAlive;

  Player({
    required this.id,
    required this.name,
    this.colorIndex = 0,
    this.isHost = false,
    this.isConnected = true,
    this.score = 0,
    this.lives = 3,
    this.isAlive = true,
  });

  Color get color =>
      LokalTheme.avatarColors[colorIndex.abs() % LokalTheme.avatarColors.length];

  String get initials {
    final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) {
      return parts.first.substring(0, parts.first.length >= 2 ? 2 : 1).toUpperCase();
    }
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  Player copyWith({
    String? id,
    String? name,
    int? colorIndex,
    bool? isHost,
    bool? isConnected,
    int? score,
    int? lives,
    bool? isAlive,
  }) {
    return Player(
      id: id ?? this.id,
      name: name ?? this.name,
      colorIndex: colorIndex ?? this.colorIndex,
      isHost: isHost ?? this.isHost,
      isConnected: isConnected ?? this.isConnected,
      score: score ?? this.score,
      lives: lives ?? this.lives,
      isAlive: isAlive ?? this.isAlive,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'colorIndex': colorIndex,
        'isHost': isHost,
        'isConnected': isConnected,
        'score': score,
        'lives': lives,
        'isAlive': isAlive,
      };

  factory Player.fromJson(Map<String, dynamic> json) => Player(
        id: json['id']?.toString() ?? '',
        name: json['name']?.toString() ?? 'Player',
        colorIndex: (json['colorIndex'] as num?)?.toInt() ?? 0,
        isHost: json['isHost'] == true,
        isConnected: json['isConnected'] != false,
        score: (json['score'] as num?)?.toInt() ?? 0,
        lives: (json['lives'] as num?)?.toInt() ?? 3,
        isAlive: json['isAlive'] != false,
      );
}
