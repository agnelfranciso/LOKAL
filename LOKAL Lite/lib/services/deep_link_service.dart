import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

class DeepLinkService {
  DeepLinkService._();
  static final DeepLinkService instance = DeepLinkService._();

  static const MethodChannel _channel =
      MethodChannel('com.agnelfrancis.lokal/deep_links');

  /// Emits a 4-character uppercase room code whenever the app opens via a room link.
  final ValueNotifier<String?> pendingRoomCode = ValueNotifier<String?>(null);

  bool _initialized = false;

  Future<void> init() async {
    if (_initialized) return;
    _initialized = true;

    _channel.setMethodCallHandler((call) async {
      if (call.method == 'onDeepLink' && call.arguments is String) {
        _handleUriString(call.arguments as String);
      }
    });

    try {
      final initial = await _channel.invokeMethod<String>('getInitialLink');
      if (initial != null && initial.isNotEmpty) {
        _handleUriString(initial);
      }
    } catch (_) {
      // Ignore on unsupported platforms or tests
    }
  }

  void _handleUriString(String raw) {
    final code = extractRoomCode(raw);
    if (code != null) {
      pendingRoomCode.value = code;
    }
  }

  static String? extractRoomCode(String raw) {
    final match = RegExp(
      r'(?:room[=/]|/room/|lokal://room/)([A-Za-z0-9]{4})(?:[/?#]|$)',
      caseSensitive: false,
    ).firstMatch(raw.trim());
    if (match != null) {
      return match.group(1)!.toUpperCase();
    }
    final uri = Uri.tryParse(raw.trim());
    final qp = uri?.queryParameters['room'];
    if (qp != null && RegExp(r'^[A-Za-z0-9]{4}$').hasMatch(qp)) {
      return qp.toUpperCase();
    }
    return null;
  }

  void clearPendingRoom() {
    pendingRoomCode.value = null;
  }

  Future<void> shareRoomInvite(String roomCode) async {
    final url = 'https://lokal-party.vercel.app/room=$roomCode';
    final text = 'Join my LOKAL room ($roomCode): $url';
    try {
      await _channel.invokeMethod('shareText', {'text': text});
    } catch (_) {
      await Clipboard.setData(ClipboardData(text: url));
    }
  }
}
