import 'dart:convert';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class ApiService {
  static const String defaultBaseUrl = 'https://darussalambogor.ac.id/kmi';

  String _baseUrl = defaultBaseUrl;
  String? _token;
  Map<String, dynamic>? _user;

  String get baseUrl => _baseUrl;
  String? get token => _token;
  Map<String, dynamic>? get user => _user;
  bool get isLoggedIn => _token != null && _token!.isNotEmpty;

  Future<void> loadSession() async {
    final prefs = await SharedPreferences.getInstance();
    final savedUrl = prefs.getString('api_base_url');
    if (savedUrl == null ||
        savedUrl.isEmpty ||
        savedUrl == 'https://kmi.darussalambogor.ac.id') {
      _baseUrl = defaultBaseUrl;
      if (savedUrl == 'https://kmi.darussalambogor.ac.id') {
        await prefs.setString('api_base_url', defaultBaseUrl);
      }
    } else {
      _baseUrl = savedUrl;
    }
    _token = prefs.getString('api_token');
    final userStr = prefs.getString('api_user');
    if (userStr != null && userStr.isNotEmpty) {
      try {
        _user = jsonDecode(userStr) as Map<String, dynamic>;
      } catch (_) {
        _user = null;
      }
    }
  }

  Future<void> setBaseUrl(String url) async {
    _baseUrl = url.trim().replaceAll(RegExp(r'/+$'), '');
    if (_baseUrl.isEmpty) _baseUrl = defaultBaseUrl;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('api_base_url', _baseUrl);
  }

  Future<Map<String, dynamic>> login({
    required String username,
    required String password,
    String? customBaseUrl,
  }) async {
    if (customBaseUrl != null && customBaseUrl.trim().isNotEmpty) {
      await setBaseUrl(customBaseUrl);
    }

    final uri = Uri.parse('$_baseUrl/api/mobile/login');
    final resp = await http
        .post(
          uri,
          headers: {'Content-Type': 'application/json', 'Accept': 'application/json'},
          body: jsonEncode({
            'username': username.trim(),
            'password': password,
            'device_name': 'KMI Mobile Flutter',
          }),
        )
        .timeout(const Duration(seconds: 15));

    final data = jsonDecode(resp.body) as Map<String, dynamic>;
    if (resp.statusCode == 200 && data['success'] == true) {
      _token = data['token'] as String?;
      _user = data['user'] as Map<String, dynamic>?;
      final prefs = await SharedPreferences.getInstance();
      if (_token != null) await prefs.setString('api_token', _token!);
      if (_user != null) await prefs.setString('api_user', jsonEncode(_user));
      return {'success': true};
    }

    return {
      'success': false,
      'message': data['message'] ?? 'Login gagal (${resp.statusCode})',
    };
  }

  Future<void> logout({String? fcmToken}) async {
    try {
      if (_token != null) {
        await http
            .post(
              Uri.parse('$_baseUrl/api/mobile/logout'),
              headers: {
                ..._authHeaders(),
                if (fcmToken != null && fcmToken.isNotEmpty)
                  'Content-Type': 'application/json',
              },
              body: (fcmToken != null && fcmToken.isNotEmpty)
                  ? jsonEncode({'fcm_token': fcmToken})
                  : null,
            )
            .timeout(const Duration(seconds: 5));
      }
    } catch (_) {}

    _token = null;
    _user = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('api_token');
    await prefs.remove('api_user');
    for (final k in prefs.getKeys().where((k) => k.startsWith('kalender_cache_')).toList()) {
      await prefs.remove(k);
    }
  }

  Map<String, String> _authHeaders() => {
        'Accept': 'application/json',
        if (_token != null) 'Authorization': 'Bearer $_token',
      };

  Future<Map<String, dynamic>> _get(String path, {Map<String, String>? query}) async {
    final uri = Uri.parse('$_baseUrl$path').replace(queryParameters: query);
    final resp = await http
        .get(uri, headers: _authHeaders())
        .timeout(const Duration(seconds: 15));
    final data = jsonDecode(resp.body) as Map<String, dynamic>;
    if (resp.statusCode == 401) {
      await logout();
      throw Exception('Sesi berakhir, silakan login ulang.');
    }
    if (resp.statusCode != 200 || data['success'] != true) {
      throw Exception(data['message'] ?? 'Gagal memuat data (${resp.statusCode})');
    }
    return data;
  }

  Future<void> _saveUser(dynamic userObj) async {
    if (userObj is Map<String, dynamic>) {
      _user = Map<String, dynamic>.from(userObj);
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('api_user', jsonEncode(_user));
    }
  }

  Future<Map<String, dynamic>> fetchDashboard() async {
    final data = await _get('/api/mobile/dashboard');
    await _saveUser(data['user']);
    return data;
  }

  Future<Map<String, dynamic>> fetchProfile() async {
    final data = await _get('/api/mobile/profile');
    await _saveUser(data['user']);
    return data;
  }

  Future<List<Map<String, dynamic>>> fetchKalenderAkademik({
    required String month,
    bool forceRefresh = false,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final cacheKey = 'kalender_cache_$month';

    if (!forceRefresh) {
      final cached = prefs.getString(cacheKey);
      if (cached != null && cached.isNotEmpty) {
        try {
          final decoded = jsonDecode(cached) as List<dynamic>;
          return decoded
              .map((e) => Map<String, dynamic>.from(e as Map))
              .toList();
        } catch (_) {}
      }
    }

    final data =
        await _get('/api/mobile/kalender-akademik', query: {'month': month});
    final items = List<Map<String, dynamic>>.from(data['items'] ?? []);
    await prefs.setString(cacheKey, jsonEncode(items));
    return items;
  }

  Future<List<Map<String, dynamic>>> fetchPresensi({
    String? date,
    String? month,
  }) async {
    final data = await _get('/api/mobile/presensi', query: {
      if (date != null && date.isNotEmpty) 'date': date,
      if (month != null && month.isNotEmpty) 'month': month,
    });
    return List<Map<String, dynamic>>.from(data['items'] ?? []);
  }

  Future<List<Map<String, dynamic>>> fetchTanqih({
    String? date,
    String? month,
  }) async {
    final data = await _get('/api/mobile/tanqih', query: {
      if (date != null && date.isNotEmpty) 'date': date,
      if (month != null && month.isNotEmpty) 'month': month,
    });
    return List<Map<String, dynamic>>.from(data['items'] ?? []);
  }

  Future<List<Map<String, dynamic>>> fetchJadwal() async {
    final data = await _get('/api/mobile/jadwal');
    return List<Map<String, dynamic>>.from(data['items'] ?? []);
  }

  Future<List<Map<String, dynamic>>> fetchAbsensiMengajar({
    String? date,
    String? month,
  }) async {
    final data = await _get('/api/mobile/absensi-mengajar', query: {
      if (date != null && date.isNotEmpty) 'date': date,
      if (month != null && month.isNotEmpty) 'month': month,
    });
    return List<Map<String, dynamic>>.from(data['items'] ?? []);
  }

  Future<Map<String, dynamic>> uploadProfilePhoto(Uint8List bytes, String filename) async {
    final uri = Uri.parse('$_baseUrl/api/mobile/profile/photo');
    final req = http.MultipartRequest('POST', uri)
      ..headers.addAll(_authHeaders())
      ..files.add(http.MultipartFile.fromBytes('photo', bytes, filename: filename));

    final streamed = await req.send().timeout(const Duration(seconds: 25));
    final body = await streamed.stream.bytesToString();
    final data = jsonDecode(body) as Map<String, dynamic>;
    if (streamed.statusCode == 401) {
      await logout();
      throw Exception('Sesi berakhir, silakan login ulang.');
    }
    if (streamed.statusCode != 200 || data['success'] != true) {
      throw Exception(data['message'] ?? 'Gagal mengunggah foto');
    }
    await _saveUser(data['user']);
    return data;
  }

  Future<Map<String, dynamic>> updateProfile(Map<String, dynamic> payload) async {
    final uri = Uri.parse('$_baseUrl/api/mobile/profile/update');
    final resp = await http
        .post(
          uri,
          headers: {
            ..._authHeaders(),
            'Content-Type': 'application/json',
          },
          body: jsonEncode(payload),
        )
        .timeout(const Duration(seconds: 15));
    final data = jsonDecode(resp.body) as Map<String, dynamic>;
    if (resp.statusCode == 401) {
      await logout();
      throw Exception('Sesi berakhir, silakan login ulang.');
    }
    if (resp.statusCode != 200 || data['success'] != true) {
      throw Exception(data['message'] ?? 'Gagal memperbarui profil');
    }
    await _saveUser(data['user']);
    return data;
  }

  Future<void> updatePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    final uri = Uri.parse('$_baseUrl/api/mobile/profile/password');
    final resp = await http
        .post(
          uri,
          headers: {
            ..._authHeaders(),
            'Content-Type': 'application/json',
          },
          body: jsonEncode({
            'current_password': currentPassword,
            'new_password': newPassword,
          }),
        )
        .timeout(const Duration(seconds: 15));
    final data = jsonDecode(resp.body) as Map<String, dynamic>;
    if (resp.statusCode == 401) {
      await logout();
      throw Exception('Sesi berakhir, silakan login ulang.');
    }
    if (resp.statusCode != 200 || data['success'] != true) {
      throw Exception(data['message'] ?? 'Gagal memperbarui password');
    }
  }

  Future<Map<String, dynamic>> fetchNotifications() => _get('/api/mobile/notifications');

  Future<int> markNotificationRead({int? id, bool all = false}) async {
    final uri = Uri.parse('$_baseUrl/api/mobile/notifications/read');
    final resp = await http
        .post(
          uri,
          headers: {
            ..._authHeaders(),
            'Content-Type': 'application/json',
          },
          body: jsonEncode({
            if (all) 'all': true,
            if (id != null) 'id': id,
          }),
        )
        .timeout(const Duration(seconds: 15));
    final data = jsonDecode(resp.body) as Map<String, dynamic>;
    if (resp.statusCode == 401) {
      await logout();
      throw Exception('Sesi berakhir, silakan login ulang.');
    }
    if (resp.statusCode != 200 || data['success'] != true) {
      throw Exception(data['message'] ?? 'Gagal memperbarui notifikasi');
    }
    return (data['unread_count'] is int)
        ? data['unread_count'] as int
        : (int.tryParse(data['unread_count']?.toString() ?? '') ?? 0);
  }

  Future<void> registerFcmToken(String fcmToken, String platform) async {
    try {
      final uri = Uri.parse('$_baseUrl/api/mobile/notifications/fcm-token');
      await http
          .post(
            uri,
            headers: {
              ..._authHeaders(),
              'Content-Type': 'application/json',
            },
            body: jsonEncode({
              'fcm_token': fcmToken,
              'platform': platform,
            }),
          )
          .timeout(const Duration(seconds: 10));
    } catch (_) {}
  }

  Future<Map<String, dynamic>> sendTestNotification() async {
    final uri = Uri.parse('$_baseUrl/api/mobile/notifications/test');
    final resp = await http
        .post(uri, headers: _authHeaders())
        .timeout(const Duration(seconds: 15));
    final data = jsonDecode(resp.body) as Map<String, dynamic>;
    if (resp.statusCode == 401) {
      await logout();
      throw Exception('Sesi berakhir, silakan login ulang.');
    }
    if (resp.statusCode != 200 || data['success'] != true) {
      throw Exception(data['message'] ?? 'Gagal mengirim tes notifikasi');
    }
    return data;
  }

  Future<Map<String, dynamic>> getBerita({
    int limit = 6,
    int page = 1,
    bool refresh = false,
  }) =>
      _get(
        '/api/mobile/berita',
        query: {
          'limit': '$limit',
          'page': '$page',
          if (refresh) 'refresh': '1',
        },
      );

  Future<Map<String, dynamic>> getStudentDevelopment({
    int page = 1,
    int limit = 15,
  }) =>
      _get(
        '/api/mobile/student-development',
        query: {'page': '$page', 'limit': '$limit'},
      );

  Future<Map<String, dynamic>> getStudentDevelopmentOptions() =>
      _get('/api/mobile/student-development/options');

  Future<Map<String, dynamic>> createStudentObservation(
    Map<String, dynamic> payload,
  ) async {
    final uri = Uri.parse('$_baseUrl/api/mobile/student-development/store');
    final resp = await http
        .post(
          uri,
          headers: {
            ..._authHeaders(),
            'Content-Type': 'application/json',
          },
          body: jsonEncode(payload),
        )
        .timeout(const Duration(seconds: 15));
    final data = jsonDecode(resp.body) as Map<String, dynamic>;
    if (resp.statusCode == 401) {
      await logout();
      throw Exception('Sesi berakhir, silakan login ulang.');
    }
    if (resp.statusCode != 200 || data['success'] != true) {
      throw Exception(data['message'] ?? 'Gagal menyimpan observasi');
    }
    return data;
  }
}
