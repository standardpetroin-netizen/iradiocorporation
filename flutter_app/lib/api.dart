import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'models.dart';

/// Thin REST client for the iRadio Corporation API.
///
/// Point the app at your server with:
///   flutter run --dart-define=API_BASE_URL=https://api.iradiocorporation.com/api
/// The default targets a local `npm start` server on the Android emulator host.
class ApiClient {
  ApiClient({String? baseUrl})
      : baseUrl = baseUrl ??
            const String.fromEnvironment(
              'API_BASE_URL',
              defaultValue: 'http://10.0.2.2:4000/api',
            );

  final String baseUrl;
  static const _tokenKey = 'iradio.admin.token';

  String? _token;
  String? get token => _token;

  Future<void> loadToken() async {
    final prefs = await SharedPreferences.getInstance();
    _token = prefs.getString(_tokenKey);
  }

  Future<void> saveToken(String? value) async {
    _token = value;
    final prefs = await SharedPreferences.getInstance();
    if (value == null || value.isEmpty) {
      await prefs.remove(_tokenKey);
    } else {
      await prefs.setString(_tokenKey, value);
    }
  }

  bool get isSignedIn => (_token ?? '').isNotEmpty;

  Map<String, String> _headers({bool auth = false}) {
    final headers = {'Content-Type': 'application/json'};
    if (auth && isSignedIn) headers['Authorization'] = 'Bearer $_token';
    return headers;
  }

  Uri _uri(String path) => Uri.parse('$baseUrl$path');

  Future<dynamic> _send(
    String method,
    String path, {
    Map<String, dynamic>? body,
    bool auth = false,
  }) async {
    final uri = _uri(path);
    late http.Response res;
    final headers = _headers(auth: auth);
    final payload = body == null ? null : jsonEncode(body);

    switch (method) {
      case 'GET':
        res = await http.get(uri, headers: headers);
        break;
      case 'POST':
        res = await http.post(uri, headers: headers, body: payload);
        break;
      case 'PUT':
        res = await http.put(uri, headers: headers, body: payload);
        break;
      case 'PATCH':
        res = await http.patch(uri, headers: headers, body: payload);
        break;
      case 'DELETE':
        res = await http.delete(uri, headers: headers);
        break;
      default:
        throw ApiException('Unsupported method $method');
    }

    final decoded = res.body.isEmpty ? null : jsonDecode(res.body);
    if (res.statusCode >= 400) {
      final message = decoded is Map && decoded['message'] != null
          ? decoded['message'].toString()
          : 'Request failed (${res.statusCode})';
      throw ApiException(message, statusCode: res.statusCode);
    }
    return decoded;
  }

  /* ------------------------------------------------------------- public API */
  Future<List<Channel>> channels({String? genre, String? query}) async {
    final params = <String, String>{};
    if (genre != null && genre != 'all') params['genre'] = genre;
    if (query != null && query.trim().isNotEmpty) params['q'] = query.trim();
    final suffix = params.isEmpty ? '' : '?${Uri(queryParameters: params).query}';
    final data = await _send('GET', '/radio/channels$suffix') as List<dynamic>;
    return data.map((e) => Channel.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<List<Channel>> featured() async {
    final data = await _send('GET', '/radio/featured') as List<dynamic>;
    return data.map((e) => Channel.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<void> sendContact({
    required String name,
    required String email,
    required String message,
  }) async {
    await _send('POST', '/contact', body: {
      'name': name,
      'email': email,
      'message': message,
    });
  }

  /* -------------------------------------------------------------- admin API */
  Future<AdminUser> login(String email, String password) async {
    final data = await _send('POST', '/auth/login', body: {
      'email': email,
      'password': password,
    }) as Map<String, dynamic>;
    await saveToken((data['token'] ?? '').toString());
    return AdminUser.fromJson((data['user'] ?? {}) as Map<String, dynamic>);
  }

  Future<AdminUser?> me() async {
    if (!isSignedIn) return null;
    try {
      final data = await _send('GET', '/auth/me', auth: true) as Map<String, dynamic>;
      return AdminUser.fromJson((data['user'] ?? {}) as Map<String, dynamic>);
    } on ApiException catch (err) {
      if (err.statusCode == 401 || err.statusCode == 403) await saveToken(null);
      return null;
    }
  }

  Future<void> logout() => saveToken(null);

  Future<List<Channel>> adminChannels() async {
    final data = await _send('GET', '/admin/channels', auth: true) as List<dynamic>;
    return data.map((e) => Channel.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<Channel> createChannel(Map<String, dynamic> payload) async {
    final data = await _send('POST', '/admin/channels', body: payload, auth: true)
        as Map<String, dynamic>;
    return Channel.fromJson((data['channel'] ?? {}) as Map<String, dynamic>);
  }

  Future<Channel> updateChannel(String id, Map<String, dynamic> payload) async {
    final data = await _send('PUT', '/admin/channels/$id', body: payload, auth: true)
        as Map<String, dynamic>;
    return Channel.fromJson((data['channel'] ?? {}) as Map<String, dynamic>);
  }

  Future<void> deleteChannel(String id) async {
    await _send('DELETE', '/admin/channels/$id', auth: true);
  }

  Future<List<ContactMessage>> messages() async {
    final data = await _send('GET', '/admin/messages', auth: true) as List<dynamic>;
    return data.map((e) => ContactMessage.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<void> markMessage(String id, bool read) async {
    await _send('PATCH', '/admin/messages/$id', body: {'read': read}, auth: true);
  }

  Future<void> deleteMessage(String id) async {
    await _send('DELETE', '/admin/messages/$id', auth: true);
  }

  Future<Map<String, dynamic>> site() async {
    final data = await _send('GET', '/site');
    return (data as Map).cast<String, dynamic>();
  }

  Future<List<Map<String, dynamic>>> youtubeVideos() async {
    final data = await _send('GET', '/youtube/videos');
    final list = (data is Map ? data['videos'] : data) as List? ?? [];
    return list.map((e) => (e as Map).cast<String, dynamic>()).toList();
  }

  Future<Map<String, dynamic>> youtubeLive() async {
    final data = await _send('GET', '/youtube/live');
    return (data as Map).cast<String, dynamic>();
  }

  Future<Map<String, dynamic>> updateSettings(Map<String, dynamic> payload) async {
    final data = await _send('PUT', '/admin/settings', body: payload, auth: true);
    return (data as Map).cast<String, dynamic>();
  }

  Future<Map<String, dynamic>> stats() async {
    return await _send('GET', '/admin/stats', auth: true) as Map<String, dynamic>;
  }
}

class ApiException implements Exception {
  ApiException(this.message, {this.statusCode});
  final String message;
  final int? statusCode;

  @override
  String toString() => message;
}
