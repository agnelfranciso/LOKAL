import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ReleaseUpdateInfo {
  final String version;
  final Uri url;

  const ReleaseUpdateInfo({required this.version, required this.url});
}

bool isLaterStableVersion(String releaseTag, String currentVersion) {
  final release = _Version.parse(releaseTag);
  final current = _Version.parse(currentVersion);
  return release != null && current != null && release.compareTo(current) > 0;
}

class ReleaseUpdateService {
  static const _enabled = !bool.fromEnvironment(
    'FDROID_BUILD',
    defaultValue: false,
  );
  static const _lastCheckedKey = 'release_update_last_checked_ms';
  static const _checkInterval = Duration(days: 1);
  static final _latestReleaseUri =
      Uri.https('api.github.com', '/repos/agnelfranciso/LOKAL/releases/latest');

  static Future<ReleaseUpdateInfo?> checkForUpdate() async {
    if (!_enabled) return null;

    HttpClient? client;
    try {
      final preferences = await SharedPreferences.getInstance();
      final now = DateTime.now().toUtc();
      final lastChecked = preferences.getInt(_lastCheckedKey);
      if (lastChecked != null &&
          now.millisecondsSinceEpoch - lastChecked <
              _checkInterval.inMilliseconds) {
        return null;
      }
      await preferences.setInt(_lastCheckedKey, now.millisecondsSinceEpoch);

      client = HttpClient()
        ..connectionTimeout = const Duration(seconds: 8)
        ..userAgent = 'LOKAL Android update check';
      final request = await client.getUrl(_latestReleaseUri);
      request.headers
          .set(HttpHeaders.acceptHeader, 'application/vnd.github+json');
      final response = await request.close();
      if (response.statusCode == HttpStatus.notFound) return null;
      if (response.statusCode != HttpStatus.ok) {
        throw HttpException(
          'GitHub Releases returned HTTP ${response.statusCode}.',
          uri: _latestReleaseUri,
        );
      }

      final body = await response
          .transform(utf8.decoder)
          .join()
          .timeout(const Duration(seconds: 8));
      final decoded = jsonDecode(body);
      if (decoded is! Map<String, dynamic>) {
        throw const FormatException('GitHub Releases returned invalid data.');
      }
      final release = decoded;
      if (release['draft'] == true || release['prerelease'] == true) {
        return null;
      }

      final tag = release['tag_name']?.toString() ?? '';
      final currentVersion = (await PackageInfo.fromPlatform()).version;
      if (!isLaterStableVersion(tag, currentVersion)) return null;

      final parsedUrl = Uri.tryParse(release['html_url']?.toString() ?? '');
      final releaseUrl = parsedUrl != null &&
              parsedUrl.scheme == 'https' &&
              parsedUrl.host == 'github.com' &&
              parsedUrl.path.startsWith('/agnelfranciso/LOKAL/releases/')
          ? parsedUrl
          : Uri.https(
              'github.com',
              '/agnelfranciso/LOKAL/releases/tag/${Uri.encodeComponent(tag)}',
            );
      return ReleaseUpdateInfo(version: tag, url: releaseUrl);
    } on SocketException catch (error) {
      debugPrint('LOKAL release check failed: $error');
      return null;
    } on TimeoutException catch (error) {
      debugPrint('LOKAL release check timed out: $error');
      return null;
    } on HttpException catch (error) {
      debugPrint('LOKAL release check failed: $error');
      return null;
    } on FormatException catch (error) {
      debugPrint('LOKAL release response was invalid: $error');
      return null;
    } on PlatformException catch (error) {
      debugPrint('LOKAL release check could not read app metadata: $error');
      return null;
    } finally {
      client?.close(force: true);
    }
  }
}

class _Version implements Comparable<_Version> {
  final int major;
  final int minor;
  final int patch;

  const _Version(this.major, this.minor, this.patch);

  static _Version? parse(String value) {
    final match =
        RegExp(r'^v?(\d+)\.(\d+)\.(\d+)(?:\+\d+)?$').firstMatch(value.trim());
    if (match == null) return null;
    return _Version(
      int.parse(match.group(1)!),
      int.parse(match.group(2)!),
      int.parse(match.group(3)!),
    );
  }

  @override
  int compareTo(_Version other) {
    final majorResult = major.compareTo(other.major);
    if (majorResult != 0) return majorResult;
    final minorResult = minor.compareTo(other.minor);
    if (minorResult != 0) return minorResult;
    return patch.compareTo(other.patch);
  }
}
