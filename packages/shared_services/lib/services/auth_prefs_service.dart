import 'dart:core';

import 'package:shared_preferences/shared_preferences.dart';

class AuthPrefsService {
  static const String _keyIsLoggedIn = 'is_logged_in';
  static const String _keyUid = 'user_uid';
  static const String _keyName = 'user_name';
  static const String _keyEmail = 'user_email';
  static const String _keyPhotoUrl = 'user_photo_url';

  static Future<void> saveUserSession({
    required String uid,
    required String name,
    required String email,
    String? photoUrl,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyIsLoggedIn, true);
    await prefs.setString(_keyUid, uid);
    await prefs.setString(_keyName, name);
    await prefs.setString(_keyEmail, email);
    if (photoUrl != null && photoUrl.isNotEmpty) {
      await prefs.setString(_keyPhotoUrl, photoUrl);
    } else {
      await prefs.remove(_keyPhotoUrl);
    }
  }

  static Future<bool> isLoggedIn() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_keyIsLoggedIn) ?? false;
  }

  static Future<Map<String, String?>> getSavedUser() async {
    final prefs = await SharedPreferences.getInstance();
    return {
      'uid': prefs.getString(_keyUid),
      'name': prefs.getString(_keyName),
      'email': prefs.getString(_keyEmail),
      'photoUrl': prefs.getString(_keyPhotoUrl),
    };
  }

  static Future<void> clearSession() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_keyIsLoggedIn);
    await prefs.remove(_keyUid);
    await prefs.remove(_keyName);
    await prefs.remove(_keyEmail);
    await prefs.remove(_keyPhotoUrl);
  }
}