import 'package:dio/dio.dart';

import '../core/config.dart';
import '../core/secure_store.dart';
import '../models/models.dart';

class ApiClient {
  ApiClient(this._store)
      : _dio = Dio(
          BaseOptions(
            baseUrl: AppConfig.apiBaseUrl,
            connectTimeout: const Duration(seconds: 12),
            receiveTimeout: const Duration(seconds: 15),
            headers: const {
              'Accept': 'application/json',
              'User-Agent': 'McidHubMobile/1.0.4 (Android)',
              'Origin': AppConfig.apiBaseUrl,
            },
          ),
        ) {
    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          final cookie = await _store.readSessionCookie();
          if (cookie != null && cookie.isNotEmpty) {
            options.headers['Cookie'] = cookie;
          }
          handler.next(options);
        },
        onResponse: (response, handler) async {
          final setCookies = response.headers['set-cookie'];
          if (setCookies != null && setCookies.isNotEmpty) {
            final parsed = setCookies.map((c) => c.split(';').first).join('; ');
            if (parsed.isNotEmpty) {
              await _store.saveSessionCookie(parsed);
            }
          }
          handler.next(response);
        },
      ),
    );
  }

  final SecureStore _store;
  final Dio _dio;
  Dio get rawDio => _dio;

  String extractError(Object err, {String fallback = 'Terjadi kesalahan jaringan.'}) {
    if (err is DioException) {
      final data = err.response?.data;
      if (data is Map && data['error'] != null) {
        return data['error'].toString();
      }
      final code = err.response?.statusCode;
      if (code == 429) return 'Terlalu banyak percobaan. Tunggu sebentar.';
      if (code == 503) return 'Server sedang mode maintenance.';
      if (code == 401) return 'Username atau password salah.';
      if (code != null) return 'Server mengembalikan error ($code).';
      return 'Tidak dapat terhubung ke server.';
    }
    return err.toString().replaceFirst('Exception: ', '');
  }

  Future<Map<String, dynamic>> fetchHealth() async {
    final res = await _dio.get<Map<String, dynamic>>('/api/health');
    return res.data ?? const {};
  }

  Future<List<McidItem>> fetchItems({String category = '', String query = ''}) async {
    final res = await _dio.get<List<dynamic>>(
      '/api/items',
      queryParameters: {
        if (category.isNotEmpty && category != 'Semua') 'kategori': category,
        if (query.isNotEmpty) 'q': query,
      },
    );
    final data = res.data ?? const [];
    return data
        .whereType<Map<String, dynamic>>()
        .map(McidItem.fromJson)
        .toList();
  }

  Future<String?> requestDownloadUrl(String itemId) async {
    final res = await _dio.post<Map<String, dynamic>>('/api/items/$itemId/download');
    return res.data?['url']?.toString() ?? res.data?['link']?.toString();
  }

  Future<List<Map<String, dynamic>>> fetchReviews(String itemId) async {
    try {
      final res = await _dio.get<dynamic>('/api/items/$itemId/reviews');
      final data = res.data;
      if (data is List) return data.whereType<Map<String, dynamic>>().toList();
      if (data is Map && data['reviews'] is List) {
        return (data['reviews'] as List).whereType<Map<String, dynamic>>().toList();
      }
      return const [];
    } catch (_) {
      return const [];
    }
  }

  Future<McidUser?> fetchMe() async {
    try {
      final res = await _dio.get<Map<String, dynamic>>('/api/auth/me');
      final u = res.data?['user'];
      if (u is Map<String, dynamic>) return McidUser.fromJson(u);
      return null;
    } catch (_) {
      return null;
    }
  }

  Future<McidUser> login(String username, String password) async {
    final res = await _dio.post<Map<String, dynamic>>(
      '/api/auth/login',
      data: {'username': username.trim(), 'password': password},
    );
    final u = res.data?['user'];
    if (u is Map<String, dynamic>) return McidUser.fromJson(u);
    throw Exception('Respons login tidak valid.');
  }

  Future<McidUser> register(String username, String password, String nama) async {
    final res = await _dio.post<Map<String, dynamic>>(
      '/api/auth/register',
      data: {'username': username.trim(), 'password': password, 'nama': nama.trim()},
    );
    final u = res.data?['user'];
    if (u is Map<String, dynamic>) return McidUser.fromJson(u);
    throw Exception('Respons daftar tidak valid.');
  }

  Future<void> logout() async {
    try {
      await _dio.post<void>('/api/auth/logout');
    } finally {
      await _store.clearSessionCookie();
    }
  }

  Future<List<ChatMessage>> fetchMessages() async {
    final res = await _dio.get<List<dynamic>>('/api/chat/messages');
    final data = res.data ?? const [];
    return data
        .whereType<Map<String, dynamic>>()
        .map(ChatMessage.fromJson)
        .toList();
  }

  Future<void> sendMessage(String teks) async {
    await _dio.post<void>('/api/chat/messages', data: {'teks': teks.trim()});
  }

  Future<List<AddonRequest>> fetchRequests() async {
    final res = await _dio.get<List<dynamic>>('/api/requests');
    final data = res.data ?? const [];
    return data
        .whereType<Map<String, dynamic>>()
        .map(AddonRequest.fromJson)
        .toList();
  }

  Future<void> createRequest(String judul, String kategori, String deskripsi) async {
    await _dio.post<void>(
      '/api/requests',
      data: {'judul': judul.trim(), 'kategori': kategori, 'deskripsi': deskripsi.trim()},
    );
  }

  Future<void> upvoteRequest(String id) async {
    await _dio.post<void>('/api/requests/$id/upvote');
  }

  Future<void> submitReview(String itemId, int rating, String komentar) async {
    await _dio.post<void>(
      '/api/items/$itemId/reviews',
      data: {'rating': rating, 'komentar': komentar.trim(), 'text': komentar.trim()},
    );
  }

  Future<void> reportLink(String itemId, String alasan) async {
    await _dio.post<void>(
      '/api/items/$itemId/report-link',
      data: {'alasan': alasan.trim(), 'reason': alasan.trim()},
    );
  }

  Future<bool> isBookmarked(String itemId) async {
    try {
      final res = await _dio.get<dynamic>('/api/bookmarks');
      final list = res.data;
      if (list is List) {
        return list.any((e) {
          if (e is Map) return (e['id'] ?? e['itemId'] ?? '').toString() == itemId;
          return e.toString() == itemId;
        });
      }
      return false;
    } catch (_) {
      return false;
    }
  }

  Future<void> setBookmark(String itemId, bool save) async {
    if (save) {
      await _dio.post<void>('/api/bookmarks/$itemId');
    } else {
      await _dio.delete<void>('/api/bookmarks/$itemId');
    }
  }
}
