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
  final Uri? apkUrl;
  final String? apkName;
  final int apkSizeBytes;
  final String abiLabel;

  const ReleaseUpdateInfo({
    required this.version,
    required this.url,
    this.notes = '',
    this.apkUrl,
    this.apkName,
    this.apkSizeBytes = 0,
    this.abiLabel = 'arm64-v8a',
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

class ApkDownloadResult {
  final String status; // 'started', 'permission_required'
  final String filePath;

  const ApkDownloadResult({required this.status, required this.filePath});
}

bool isLaterStableVersion(String releaseTag, String currentVersion) {
  final release = _Version.parse(releaseTag);
  final current = _Version.parse(currentVersion);
  return release != null && current != null && release.compareTo(current) > 0;
}

class ReleaseUpdateService {
  static const fallbackVersion = '1.2.0';
  static const isLiteEdition = false;
  static const MethodChannel _updaterChannel =
      MethodChannel('com.agnelfrancis.lokal/updater');

  static final _latestReleaseUri =
      Uri.https('api.github.com', '/repos/agnelfranciso/LOKAL/releases/latest');

  static Future<String> getInstalledVersion() async {
    try {
      final info = await PackageInfo.fromPlatform();
      if (info.version.trim().isNotEmpty) return info.version.trim();
    } catch (_) {}
    return fallbackVersion;
  }

  static Future<List<String>> _getDeviceAbis() async {
    try {
      final list = await _updaterChannel.invokeListMethod<String>('getDeviceAbis');
      if (list != null && list.isNotEmpty) return list;
    } catch (_) {}
    return const ['arm64-v8a', 'armeabi-v7a'];
  }

  static Map<String, dynamic>? _pickBestApkAsset(
    List<dynamic> rawAssets,
    List<String> deviceAbis,
  ) {
    final apks = rawAssets.whereType<Map<String, dynamic>>().where((a) {
      final name = (a['name']?.toString() ?? '').toLowerCase();
      if (!name.endsWith('.apk')) return false;
      final isLite = name.contains('lite');
      return isLiteEdition ? isLite : !isLite;
    }).toList();

    if (apks.isEmpty) return null;

    for (final abi in deviceAbis) {
      final lowerAbi = abi.toLowerCase();
      for (final asset in apks) {
        final name = (asset['name']?.toString() ?? '').toLowerCase();
        if (name.contains(lowerAbi)) return asset;
      }
    }

    for (final asset in apks) {
      final name = (asset['name']?.toString() ?? '').toLowerCase();
      if (name.contains('arm64-v8a')) return asset;
    }
    return apks.first;
  }

  static String cleanChangelog(String raw) {
    return raw
        .split('\n')
        .map((line) {
          var l = line.trim();
          if (l.startsWith('### ')) l = l.substring(4);
          if (l.startsWith('## ')) l = '\n${l.substring(3).toUpperCase()}';
          if (l.startsWith('# ')) l = l.substring(2);
          if (l.startsWith('- ') || l.startsWith('* ')) {
            l = '• ${l.substring(2)}';
          }
          l = l
              .replaceAll('**', '')
              .replaceAll('`', '')
              .replaceAll(RegExp(r'\*([^*]+)\*'), r'$1');
          return l;
        })
        .where((l) => l.isNotEmpty)
        .join('\n');
  }

  /// Checks GitHub Releases on app boot and returns update info if newer.
  static Future<ReleaseUpdateInfo?> checkForUpdate() async {
    final res = await checkManually();
    return res.status == UpdateCheckStatus.updateAvailable ? res.update : null;
  }

  /// Full check used by both boot check and the in-settings Updater sheet.
  static Future<UpdateCheckResult> checkManually() async {
    final currentVersion = await getInstalledVersion();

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

      final rawAssets = decoded['assets'];
      final abis = await _getDeviceAbis();
      final matchedAsset =
          rawAssets is List ? _pickBestApkAsset(rawAssets, abis) : null;
      final apkUrlStr = matchedAsset?['browser_download_url']?.toString();
      final apkName = matchedAsset?['name']?.toString();
      final apkSize = (matchedAsset?['size'] as num?)?.toInt() ?? 0;
      var abiLabel = abis.first;
      if (apkName != null) {
        for (final candidate in const ['arm64-v8a', 'armeabi-v7a', 'x86_64']) {
          if (apkName.toLowerCase().contains(candidate)) {
            abiLabel = candidate;
            break;
          }
        }
      }

      final notes = decoded['body']?.toString().trim() ?? '';
      return UpdateCheckResult(
        status: UpdateCheckStatus.updateAvailable,
        currentVersion: currentVersion,
        update: ReleaseUpdateInfo(
          version: tag,
          url: releaseUrl,
          notes: notes,
          apkUrl: apkUrlStr != null ? Uri.tryParse(apkUrlStr) : null,
          apkName: apkName,
          apkSizeBytes: apkSize,
          abiLabel: abiLabel,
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

  static Future<ApkDownloadResult> downloadAndInstallUpdate(
    ReleaseUpdateInfo info, {
    required void Function(double progress, int receivedBytes, int totalBytes)
        onProgress,
  }) async {
    final downloadUri = info.apkUrl;
    if (downloadUri == null) {
      throw const FormatException('No compatible APK asset found for this device.');
    }

    final cacheDir =
        await _updaterChannel.invokeMethod<String>('getUpdateCacheDir');
    if (cacheDir == null || cacheDir.isEmpty) {
      throw const FileSystemException('Could not access update cache directory.');
    }

    final safeName = (info.apkName ?? 'lokal_${info.version}.apk')
        .replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
    final outFile = File('$cacheDir/$safeName');
    if (await outFile.exists()) {
      await outFile.delete();
    }

    final client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 15)
      ..userAgent = 'LOKAL Android Updater';
    try {
      final req = await client.getUrl(downloadUri);
      final res = await req.close();
      if (res.statusCode < 200 || res.statusCode >= 300) {
        throw HttpException('Download failed (HTTP ${res.statusCode}).');
      }

      final total = res.contentLength > 0 ? res.contentLength : info.apkSizeBytes;
      var received = 0;
      final sink = outFile.openWrite();
      try {
        await for (final chunk in res) {
          sink.add(chunk);
          received += chunk.length;
          final pct = total > 0 ? (received / total).clamp(0.0, 1.0) : 0.0;
          onProgress(pct, received, total);
        }
        await sink.flush();
      } finally {
        await sink.close();
      }

      final installStatus = await installLocalApk(outFile.path);
      return ApkDownloadResult(status: installStatus, filePath: outFile.path);
    } finally {
      client.close(force: true);
    }
  }

  static Future<String> installLocalApk(String filePath) async {
    final res = await _updaterChannel.invokeMethod<String>(
      'installApk',
      {'path': filePath},
    );
    return res ?? 'started';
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
