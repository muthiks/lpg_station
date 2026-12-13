import 'dart:async';
import 'dart:convert';

import 'package:lpg_station/services/api_config.dart';
import 'package:http/http.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AuthService {
  static final AuthService instance = AuthService._internal();
  String? _token;
  DateTime? _expiryDate;
  String? _userId;
  Timer? _authTimer;
  String? _userRole;
  String? _userName; // the name typed at sign-in, shown on Home and Profile

  // ------------------------
  // API
  // ------------------------
  // Server is picked at run/build time: see ApiConfig (default live, --dart-define=API=demo|local|<url>).
  static String get _baseUrl => ApiConfig.accountApi;

  factory AuthService() {
    return instance;
  }

  AuthService._internal();

  // ------------------------
  // Getters
  // ------------------------

  bool get isAuth => _token != null;
  String? get userId => _userId;
  String? get userRole => _userRole;
  String? get userName => _userName;

  String? get token {
    if (_expiryDate != null &&
        _expiryDate!.isAfter(DateTime.now()) &&
        _token != null) {
      return _token;
    }
    return null;
  }

  // Check if user is logged in
  Future<bool> isLoggedIn() async {
    final prefs = await SharedPreferences.getInstance();

    // Read from 'userData' JSON (same as autoLogin)
    if (!prefs.containsKey('userData')) {
      return false;
    }

    try {
      final extractedUserData =
          json.decode(prefs.getString('userData')!) as Map;
      final expiryDate = DateTime.parse(extractedUserData['expiryDate']);

      if (expiryDate.isBefore(DateTime.now())) {
        return false;
      }

      // Load user data into memory
      _token = extractedUserData['token'];
      _userId = extractedUserData['userId'];
      _userRole = extractedUserData['userRole']; // ← This will now work!
      _userName = extractedUserData['userName'];
      _expiryDate = expiryDate;

      return true;
    } catch (e) {
      print('Error in isLoggedIn: $e');
      return false;
    }
  }

  Future<Map<String, dynamic>> login(String userName, String password) async {
    try {
      var body = jsonEncode({'UserName': userName, 'Password': password});

      final response = await post(
        Uri.parse('$_baseUrl/Login'),
        body: body,
        headers: {"content-type": "application/json"},
      );
      // log('STATUS: ${response.statusCode}');
      // log('BODY: ${response.body}');

      Map<String, dynamic> responseData;
      try {
        responseData = jsonDecode(response.body) as Map<String, dynamic>;
      } catch (_) {
        // Not JSON (wrong address, server error page): say which server answered.
        responseData = {
          'LoginError':
              'The server at ${ApiConfig.server} answered ${response.statusCode}. '
              'Check that the API is running and the app points at it.',
        };
      }

      if (responseData['token'] != null) {
        _token = responseData['token'];
        _expiryDate = DateTime.parse(responseData['expiration']);
        _userId = responseData['userid'];
        _userRole = responseData['userRole'];
        _userName = userName;
        _autoLogout();
        // notifyListeners();
        final prefs = await SharedPreferences.getInstance();
        final userData = json.encode({
          'token': _token,
          'userId': _userId,
          'expiryDate': _expiryDate?.toIso8601String(),
          'userRole': _userRole,
          'userName': _userName,
        });
        prefs.setString('userData', userData);
      } else {}

      return responseData;
    } catch (error) {
      throw Exception('Failed to load User Data: $error');
    }
  }

  // ------------------------
  // Auto Login
  // ------------------------
  Future<bool> autoLogin() async {
    final prefs = await SharedPreferences.getInstance();
    if (!prefs.containsKey('userData')) {
      return false;
    }
    final extractedUserData =
        json.decode(prefs.getString('userData').toString()) as Map;
    final expiryDate = DateTime.parse(extractedUserData['expiryDate']);

    if (expiryDate.isBefore(DateTime.now())) {
      return false;
    }
    _token = extractedUserData['token'];
    _userId = extractedUserData['userId'];
    _expiryDate = expiryDate;
    _userRole = extractedUserData['userRole'];
    _userName = extractedUserData['userName'];
    // notifyListeners();
    _autoLogout();
    return true;
  }

  // ------------------------
  // Logout (USE THIS EVERYWHERE)
  // ------------------------
  Future<void> logout() async {
    _token = null;
    _userId = null;
    _expiryDate = null;
    _userRole = null;
    _userName = null;
    if (_authTimer != null) {
      _authTimer!.cancel();
      _authTimer = null;
    }
    // notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    prefs.clear();
  }

  // ------------------------
  // Auto Logout
  // ------------------------
  void _autoLogout() {
    _authTimer?.cancel();

    if (_expiryDate == null) return;

    final secondsToExpiry = _expiryDate!.difference(DateTime.now()).inSeconds;

    _authTimer = Timer(Duration(seconds: secondsToExpiry), logout);
  }
}
