import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:package_info_plus/package_info_plus.dart';

class ReleaseUpdateInfo {
  final String version;
  final Uri url;
  final String notes;

  const ReleaseUpdateInfo({
    required this.version,
    required this.url,
    this.notes = '',
  });
}

enum UpdateCheckStatus { upToDate, updateAvailable, error }

class UpdateCheckResult {
  final UpdateCheckStatus status;
  final String currentVersion;
  final ReleaseUpdateInfo? update;
  final String? error;

  const UpdateCheckResult({
    required this.status,
    required this.currentVersion,
    this.update,
    this.error,
  });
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
  static const fallbackVersion = '1.2.0';
  static final _latestReleaseUri =
      Uri.https('api.github.com', '/repos/agnelfranciso/LOKAL/releases/latest');

  static Future<String> getInstalledVersion() async {
    try {
      final info = await PackageInfo.fromPlatform();
      if (info.version.trim().isNotEmpty) return info.version.trim();
    } catch (_) {}
    return fallbackVersion;
  }

  /// Checks GitHub Releases on app boot and returns update info if newer.
  static Future<ReleaseUpdateInfo?> checkForUpdate() async {
    final res = await checkManually();
    return res.status == UpdateCheckStatus.updateAvailable ? res.update : null;
  }

  /// Full check used by both boot check and the in-settings Updater sheet.
  static Future<UpdateCheckResult> checkManually() async {
    final currentVersion = await getInstalledVersion();
    if (!_enabled) {
      return UpdateCheckResult(
        status: UpdateCheckStatus.upToDate,
        currentVersion: currentVersion,
      );
    }

    HttpClient? client;
    try {
      client = HttpClient()
        ..connectionTimeout = const Duration(seconds: 8)
        ..userAgent = 'LOKAL Android update check';
      final request = await client.getUrl(_latestReleaseUri);
      request.headers
          .set(HttpHeaders.acceptHeader, 'application/vnd.github+json');
      final response = await request.close();
      if (response.statusCode == HttpStatus.notFound) {
        return UpdateCheckResult(
          status: UpdateCheckStatus.upToDate,
          currentVersion: currentVersion,
        );
      }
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
      if (decoded['draft'] == true || decoded['prerelease'] == true) {
        return UpdateCheckResult(
          status: UpdateCheckStatus.upToDate,
          currentVersion: currentVersion,
        );
      }

      final tag = decoded['tag_name']?.toString() ?? '';
      if (!isLaterStableVersion(tag, currentVersion)) {
        return UpdateCheckResult(
          status: UpdateCheckStatus.upToDate,
          currentVersion: currentVersion,
        );
      }

      final parsedUrl = Uri.tryParse(decoded['html_url']?.toString() ?? '');
      final releaseUrl = parsedUrl != null &&
              parsedUrl.scheme == 'https' &&
              parsedUrl.host == 'github.com' &&
              parsedUrl.path.startsWith('/agnelfranciso/LOKAL/releases/')
          ? parsedUrl
          : Uri.https(
              'github.com',
              '/agnelfranciso/LOKAL/releases/tag/${Uri.encodeComponent(tag)}',
            );
      final notes = decoded['body']?.toString().trim() ?? '';
      return UpdateCheckResult(
        status: UpdateCheckStatus.updateAvailable,
        currentVersion: currentVersion,
        update: ReleaseUpdateInfo(
          version: tag,
          url: releaseUrl,
          notes: notes,
        ),
      );
    } on SocketException catch (error) {
      debugPrint('LOKAL release check failed: $error');
      return UpdateCheckResult(
        status: UpdateCheckStatus.error,
        currentVersion: currentVersion,
        error: 'No internet connection.',
      );
    } on TimeoutException catch (error) {
      debugPrint('LOKAL release check timed out: $error');
      return UpdateCheckResult(
        status: UpdateCheckStatus.error,
        currentVersion: currentVersion,
        error: 'Update check timed out.',
      );
    } on HttpException catch (error) {
      debugPrint('LOKAL release check failed: $error');
      return UpdateCheckResult(
        status: UpdateCheckStatus.error,
        currentVersion: currentVersion,
        error: error.message,
      );
    } on FormatException catch (error) {
      debugPrint('LOKAL release response was invalid: $error');
      return UpdateCheckResult(
        status: UpdateCheckStatus.error,
        currentVersion: currentVersion,
        error: 'Invalid response from GitHub.',
      );
    } on PlatformException catch (error) {
      debugPrint('LOKAL release check could not read app metadata: $error');
      return UpdateCheckResult(
        status: UpdateCheckStatus.error,
        currentVersion: currentVersion,
        error: 'Could not read app version.',
      );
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
