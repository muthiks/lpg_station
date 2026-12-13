import 'dart:io';

import 'package:flutter/foundation.dart';

/// Which API the app talks to, chosen when the app is run or built:
///
///   flutter run                                   -> live server https://lqadmin.com (default)
///   flutter run --dart-define=API=demo            -> demo server https://demo.lqadmin.com
///   flutter run --dart-define=API=local           -> API on this computer (https, port 7179)
///   flutter run --dart-define=API=local --dart-define=API_HOST=192.168.1.20
///                                                 -> API on a computer on the Wi-Fi (physical phone)
///   flutter run --dart-define=API=https://my.server.com
///                                                 -> any other server
///
/// Optional: --dart-define=API_PORT=7179 (local port, default 7179).
///
/// "local" from the Android emulator uses 10.0.2.2 (the emulator's name for this
/// computer); from the iOS simulator, desktop or web it uses localhost.
/// Release builds use the live server unless API is set.
class ApiConfig {
  static const String _api = String.fromEnvironment('API', defaultValue: 'live');
  static const String _host = String.fromEnvironment('API_HOST');
  static const String _port = String.fromEnvironment('API_PORT', defaultValue: '7179');

  static const String _live = 'https://lqadmin.com';
  static const String _demo = 'https://demo.lqadmin.com';

  /// True when talking to a development API on a computer (self-signed certificate).
  static bool get isLocal => _api.toLowerCase() == 'local';

  /// Server root, e.g. https://10.0.2.2:7179 (no trailing slash).
  static String get server {
    final api = _api.trim();
    if (api.isEmpty || api.toLowerCase() == 'live') return _live;
    if (api.toLowerCase() == 'demo') return _demo;
    if (api.toLowerCase() == 'local') return 'https://${_localHost()}:$_port';
    return api.endsWith('/') ? api.substring(0, api.length - 1) : api;
  }

  /// .../api/LpgMobile
  static String get mobileApi => '$server/api/LpgMobile';

  /// .../api/Account
  static String get accountApi => '$server/api/Account';

  /// Accept the development certificate: only for a local API, and never in a release build.
  static bool get trustDevCertificate => isLocal && !kReleaseMode;

  static String _localHost() {
    if (_host.isNotEmpty) return _host;
    if (kIsWeb) return 'localhost';
    try {
      if (Platform.isAndroid) return '10.0.2.2';
    } catch (_) {}
    return 'localhost';
  }
}
