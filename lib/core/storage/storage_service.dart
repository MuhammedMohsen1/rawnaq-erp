import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import '../constants/app_constants.dart';
import '../network/network_config.dart';

abstract class StorageService {
  Future<void> setToken(String token);
  Future<String?> getToken();
  Future<void> clearToken();

  Future<void> setRefreshToken(String token);
  Future<String?> getRefreshToken();
  Future<void> clearRefreshToken();

  Future<void> setSessionId(String sessionId);
  Future<String?> getSessionId();
  Future<void> clearSessionId();

  Future<void> setUserData(Map<String, dynamic> userData);
  Future<Map<String, dynamic>?> getUserData();
  Future<void> clearUserData();

  Future<void> setLanguage(String language);
  Future<String?> getLanguage();

  Future<void> setTheme(String theme);
  Future<String?> getTheme();

  Future<void> setOnboardingCompleted(bool completed);
  Future<bool> getOnboardingCompleted();

  // FCM Token methods
  Future<void> setFCMToken(String token);
  Future<String?> getFCMToken();
  Future<void> clearFCMToken();

  Future<void> setFCMTokenRefreshTime(String timestamp);
  Future<String?> getFCMTokenRefreshTime();
  Future<void> clearFCMTokenRefreshTime();

  Future<void> clearAll();
}

class StorageServiceImpl implements StorageService {
  late SharedPreferences _prefs;
  static const _workspaceKeyPrefix = 'rawnaq.workspace:';
  final _scope = NetworkConfig.isolatedWorkspace
      ? '$_workspaceKeyPrefix${NetworkConfig.baseUrl}:'
      : '';

  String _key(String key) => '$_scope$key';

  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
  }

  @override
  Future<void> setToken(String token) async {
    await _prefs.setString(_key(AppConstants.tokenKey), token);
  }

  String? get cachedToken => _prefs.getString(_key(AppConstants.tokenKey));

  @override
  Future<String?> getToken() async => cachedToken;

  @override
  Future<void> clearToken() async {
    await _prefs.remove(_key(AppConstants.tokenKey));
  }

  @override
  Future<void> setRefreshToken(String token) async {
    await _prefs.setString(_key(AppConstants.refreshTokenKey), token);
  }

  @override
  Future<String?> getRefreshToken() async {
    return _prefs.getString(_key(AppConstants.refreshTokenKey));
  }

  @override
  Future<void> clearRefreshToken() async {
    await _prefs.remove(_key(AppConstants.refreshTokenKey));
  }

  @override
  Future<void> setSessionId(String sessionId) async {
    await _prefs.setString(_key(AppConstants.sessionIdKey), sessionId);
  }

  @override
  Future<String?> getSessionId() async {
    return _prefs.getString(_key(AppConstants.sessionIdKey));
  }

  @override
  Future<void> clearSessionId() async {
    await _prefs.remove(_key(AppConstants.sessionIdKey));
  }

  @override
  Future<void> setUserData(Map<String, dynamic> userData) async {
    final jsonString = json.encode(userData);
    await _prefs.setString(_key(AppConstants.userDataKey), jsonString);
  }

  @override
  Future<Map<String, dynamic>?> getUserData() async {
    final jsonString = _prefs.getString(_key(AppConstants.userDataKey));
    if (jsonString != null) {
      return json.decode(jsonString) as Map<String, dynamic>;
    }
    return null;
  }

  @override
  Future<void> clearUserData() async {
    await _prefs.remove(_key(AppConstants.userDataKey));
  }

  @override
  Future<void> setLanguage(String language) async {
    await _prefs.setString(_key(AppConstants.languageKey), language);
  }

  @override
  Future<String?> getLanguage() async {
    return _prefs.getString(_key(AppConstants.languageKey));
  }

  @override
  Future<void> setTheme(String theme) async {
    await _prefs.setString(_key(AppConstants.themeKey), theme);
  }

  @override
  Future<String?> getTheme() async {
    return _prefs.getString(_key(AppConstants.themeKey));
  }

  @override
  Future<void> setOnboardingCompleted(bool completed) async {
    await _prefs.setBool(_key(AppConstants.onboardingKey), completed);
  }

  @override
  Future<bool> getOnboardingCompleted() async {
    return _prefs.getBool(_key(AppConstants.onboardingKey)) ?? false;
  }

  // FCM Token methods
  @override
  Future<void> setFCMToken(String token) async {
    await _prefs.setString(_key(AppConstants.fcmTokenKey), token);
  }

  @override
  Future<String?> getFCMToken() async {
    return _prefs.getString(_key(AppConstants.fcmTokenKey));
  }

  @override
  Future<void> clearFCMToken() async {
    await _prefs.remove(_key(AppConstants.fcmTokenKey));
  }

  @override
  Future<void> setFCMTokenRefreshTime(String timestamp) async {
    await _prefs.setString(
      _key(AppConstants.fcmTokenRefreshTimeKey),
      timestamp,
    );
  }

  @override
  Future<String?> getFCMTokenRefreshTime() async {
    return _prefs.getString(_key(AppConstants.fcmTokenRefreshTimeKey));
  }

  @override
  Future<void> clearFCMTokenRefreshTime() async {
    await _prefs.remove(_key(AppConstants.fcmTokenRefreshTimeKey));
  }

  @override
  Future<void> clearAll() async {
    final keys = _prefs.getKeys().where(
      (key) => _scope.isEmpty
          ? !key.startsWith(_workspaceKeyPrefix)
          : key.startsWith(_scope),
    );
    await Future.wait(keys.map(_prefs.remove));
  }
}
