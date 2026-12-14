import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:lpg_station/config/environment.dart';
import 'package:shared_preferences/shared_preferences.dart';

export 'package:lpg_station/config/environment.dart' show AppEnvironment;

/// The server the app talks to: development (your PC) or production
/// (https://lqadmin.com). Defaults live in lib/config/environment.dart;
/// debug builds can switch on the sign-in screen (saved on the phone).
class ApiConfig {
  static const _envKey = 'apiEnvironment';
  static const _devUrlKey = 'apiDevelopmentUrl';

  static AppEnvironment _environment = defaultEnvironment;
  static String _devUrl = developmentUrl;

  /// Load the saved choice. Call once in main() before runApp.
  static Future<void> load() async {
    if (kReleaseMode) {
      _environment = AppEnvironment.production;
      return;
    }
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_envKey);
    _environment = AppEnvironment.values.firstWhere(
      (e) => e.name == saved,
      orElse: () => defaultEnvironment,
    );
    _devUrl = prefs.getString(_devUrlKey) ?? developmentUrl;
  }

  /// Switch server (debug builds only). Sign in again afterwards.
  static Future<void> set(AppEnvironment env, {String? devUrl}) async {
    if (kReleaseMode) return;
    _environment = env;
    if (devUrl != null) _devUrl = _clean(devUrl);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_envKey, env.name);
    await prefs.setString(_devUrlKey, _devUrl);
  }

  static AppEnvironment get environment => _environment;
  static bool get isDevelopment => _environment == AppEnvironment.development;

  /// What the development address is set to ('' = automatic).
  static String get savedDevelopmentUrl => _devUrl;

  /// Development address actually used.
  static String get developmentServer =>
      _devUrl.trim().isNotEmpty ? _clean(_devUrl) : 'https://${_autoHost()}:$developmentPort';

  /// Server root, no trailing slash.
  static String get server => isDevelopment ? developmentServer : _clean(productionUrl);

  /// .../api/LpgMobile
  static String get mobileApi => '$server/api/LpgMobile';

  /// .../api/Account
  static String get accountApi => '$server/api/Account';

  /// Host whose self-signed certificate may be trusted (development API only,
  /// never in a release build).
  static String? get trustedDevHost {
    if (kReleaseMode || !isDevelopment) return null;
    return Uri.tryParse(developmentServer)?.host;
  }

  static String _clean(String url) {
    var u = url.trim();
    if (u.isNotEmpty && !u.startsWith('http')) u = 'https://$u';
    while (u.endsWith('/')) {
      u = u.substring(0, u.length - 1);
    }
    return u;
  }

  static String _autoHost() {
    if (kIsWeb) return 'localhost';
    try {
      if (Platform.isAndroid) return '10.0.2.2';
    } catch (_) {}
    return 'localhost';
  }
}
