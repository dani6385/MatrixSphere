import 'package:flutter/foundation.dart';
import 'package:url_launcher/url_launcher.dart';

/// Utilitas pembuka URL eksternal (Web, WhatsApp, Google Maps, email, telepon)
/// yang aman untuk Android, iOS, Desktop, maupun Web.
class UrlHelper {
  UrlHelper._();

  /// Membuka URL eksternal secara umum.
  static Future<bool> openUrl(
    String rawUrl, {
    LaunchMode mode = LaunchMode.externalApplication,
  }) async {
    final String trimmed = rawUrl.trim();
    if (trimmed.isEmpty) return false;
    final Uri? uri = Uri.tryParse(trimmed);
    if (uri == null) return false;
    return _launch(uri, mode: mode, webNewTab: true);
  }

  /// Membuka chat WhatsApp (`https://wa.me/628...`) dengan pesan opsional.
  static Future<bool> openWhatsApp(String phone, {String? message}) async {
    final String number = _toWhatsAppDigits(phone);
    if (number.isEmpty) return false;
    final Uri uri = Uri(
      scheme: 'https',
      host: 'wa.me',
      path: number,
      queryParameters: (message != null && message.trim().isNotEmpty)
          ? {'text': message.trim()}
          : null,
    );
    return _launch(uri, webNewTab: true);
  }

  /// Membuka lokasi di Google Maps berdasarkan titik koordinat.
  static Future<bool> openGoogleMaps({
    required double latitude,
    required double longitude,
    String? label,
  }) async {
    final String query = (label != null && label.trim().isNotEmpty)
        ? '$latitude,$longitude(${label.trim()})'
        : '$latitude,$longitude';
    final Uri uri = Uri.https(
      'www.google.com',
      '/maps/search/',
      {'api': '1', 'query': query},
    );
    return _launch(uri, webNewTab: true);
  }

  /// Membuka aplikasi email bawaan (`mailto:`).
  static Future<bool> openEmail(
    String email, {
    String? subject,
    String? body,
  }) async {
    final String trimmed = email.trim();
    if (trimmed.isEmpty) return false;
    final Map<String, String> params = <String, String>{};
    if (subject != null && subject.trim().isNotEmpty) {
      params['subject'] = subject.trim();
    }
    if (body != null && body.trim().isNotEmpty) {
      params['body'] = body.trim();
    }
    final Uri uri = Uri(
      scheme: 'mailto',
      path: trimmed,
      queryParameters: params.isEmpty ? null : params,
    );
    return _launch(uri);
  }

  /// Membuka dialer telepon (`tel:`).
  static Future<bool> openPhone(String phone) async {
    final String cleaned = phone.replaceAll(RegExp(r'[^0-9+]'), '');
    if (cleaned.isEmpty) return false;
    final Uri uri = Uri(scheme: 'tel', path: cleaned);
    return _launch(uri);
  }

  static String _toWhatsAppDigits(String raw) {
    final String cleaned = raw.replaceAll(RegExp(r'[^0-9+]'), '');
    if (cleaned.isEmpty) return '';
    if (cleaned.startsWith('+62')) return cleaned.substring(1);
    if (cleaned.startsWith('62')) return cleaned;
    if (cleaned.startsWith('0')) return '62${cleaned.substring(1)}';
    if (cleaned.startsWith('8')) return '62$cleaned';
    return cleaned.replaceAll('+', '');
  }

  static Future<bool> _launch(
    Uri uri, {
    LaunchMode mode = LaunchMode.externalApplication,
    bool webNewTab = false,
  }) async {
    try {
      return await launchUrl(
        uri,
        mode: mode,
        webOnlyWindowName: (kIsWeb && webNewTab) ? '_blank' : null,
      );
    } catch (e) {
      debugPrint('UrlHelper gagal membuka $uri: $e');
      return false;
    }
  }
}
