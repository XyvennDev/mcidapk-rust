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
            headers: const {'Accept': 'application/json'},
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
}
