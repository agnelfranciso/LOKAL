import 'dart:io';

import 'package:device_info_plus/device_info_plus.dart';
import 'package:package_info_plus/package_info_plus.dart';

class BugReportMetadata {
  final String deviceDetails;
  final String operatingSystem;
  final String appVersion;

  const BugReportMetadata({
    required this.deviceDetails,
    required this.operatingSystem,
    required this.appVersion,
  });

  static Future<BugReportMetadata> collect() async {
    try {
      final deviceInfo = await DeviceInfoPlugin().deviceInfo;
      String version = '1.2.0';
      try {
        final packageInfo = await PackageInfo.fromPlatform();
        if (packageInfo.version.trim().isNotEmpty) {
          version = '${packageInfo.version}+${packageInfo.buildNumber}';
        }
      } catch (_) {}

      return BugReportMetadata(
        deviceDetails: _deviceDetails(deviceInfo),
        operatingSystem: _operatingSystem(deviceInfo),
        appVersion: version,
      );
    } catch (_) {
      return BugReportMetadata(
        deviceDetails: 'Device model unavailable',
        operatingSystem:
            '${Platform.operatingSystem} ${Platform.operatingSystemVersion}',
        appVersion: '1.2.0',
      );
    }
  }

  static String _deviceDetails(BaseDeviceInfo info) {
    if (info is AndroidDeviceInfo) {
      return _join([
        'Manufacturer: ${info.manufacturer}',
        'Brand: ${info.brand}',
        'Model: ${info.model}',
        'Device: ${info.device}',
        'Product: ${info.product}',
        'Supported ABIs: ${info.supportedAbis.join(', ')}',
        'Physical device: ${info.isPhysicalDevice}',
      ]);
    }

    if (info is IosDeviceInfo) {
      return _join([
        'Model: ${info.model}',
        'Hardware model: ${info.utsname.machine}',
        'Physical device: ${info.isPhysicalDevice}',
      ]);
    }

    if (info is WindowsDeviceInfo) {
      return _join([
        'Product: ${info.productName}',
        'CPU cores: ${info.numberOfCores}',
        'Memory: ${info.systemMemoryInMegabytes} MB',
      ]);
    }

    if (info is MacOsDeviceInfo) {
      return _join([
        'Model: ${info.model}',
        'CPU cores: ${info.activeCPUs}',
        'Memory: ${info.memorySize} bytes',
      ]);
    }

    if (info is LinuxDeviceInfo) {
      return _join([
        'Distribution: ${info.prettyName}',
        'Version: ${info.version}',
      ]);
    }

    return 'Device model unavailable';
  }

  static String _operatingSystem(BaseDeviceInfo info) {
    if (info is AndroidDeviceInfo) {
      return 'Android ${info.version.release} (API ${info.version.sdkInt})';
    }

    if (info is IosDeviceInfo) {
      return '${info.systemName} ${info.systemVersion}';
    }

    if (info is WindowsDeviceInfo) {
      return 'Windows ${info.majorVersion}.${info.minorVersion} '
          '(build ${info.buildNumber})';
    }

    if (info is MacOsDeviceInfo) {
      return 'macOS ${info.osRelease}';
    }

    if (info is LinuxDeviceInfo) {
      return '${info.prettyName} ${info.version}';
    }

    return '${Platform.operatingSystem} ${Platform.operatingSystemVersion}';
  }

  static String _join(List<String> values) => values
      .where((value) => !value.endsWith(': ') && !value.endsWith(': null'))
      .join('; ');
}

String buildBugReportBody({
  required BugReportMetadata metadata,
  required String appVariant,
  required String playMode,
  required String familySafe,
  required String defaultLanVisibility,
  required String game,
  required String whatHappened,
  required String steps,
  required String errorDetails,
}) {
  String orPlaceholder(String value, String placeholder) =>
      value.trim().isEmpty ? placeholder : value.trim();

  return '''
### Device & Mode
- **Device / OS:** ${metadata.deviceDetails} / ${metadata.operatingSystem}
- **LOKAL Version:** $appVariant ${metadata.appVersion}
- **Play Mode:** ${orPlaceholder(playMode, 'Not specified')}
- **Family Safe:** $familySafe
- **Default LAN Visibility:** $defaultLanVisibility

### What Happened
${orPlaceholder(whatHappened, 'Not provided. Please describe what happened.')}

### Steps to Reproduce
1. Open game: ${orPlaceholder(game, 'Not specified')}
2. Tap / Steps: ${orPlaceholder(steps, 'Not provided')}
3. Error shown: ${orPlaceholder(errorDetails, 'None provided')}

### Error / Stack Trace (if any)
```
${orPlaceholder(errorDetails, 'None provided')}
```
''';
}

Uri buildBugReportUri({required String title, required String body}) {
  return Uri.https(
    'github.com',
    '/agnelfranciso/LOKAL/issues/new',
    {
      'labels': 'bug',
      'title': title,
      'body': body,
    },
  );
}
