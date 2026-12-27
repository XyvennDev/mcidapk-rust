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
              'User-Agent': 'McidHub-APK/1.0.8 (Android)',
              'X-Mcid-Client': 'android-apk',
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
            final existingRaw = await _store.readSessionCookie() ?? '';
            final jar = <String, String>{};
            for (final part in existingRaw.split(';')) {
              final eq = part.indexOf('=');
              if (eq > 0) {
                final k = part.substring(0, eq).trim();
                final v = part.substring(eq + 1).trim();
                if (k.isNotEmpty && v.isNotEmpty) jar[k] = v;
              }
            }
            for (final rawHeader in setCookies) {
              final segments = rawHeader.split(';');
              final pair = segments.first.trim();
              final eq = pair.indexOf('=');
              if (eq <= 0) continue;
              final name = pair.substring(0, eq).trim();
              final value = pair.substring(eq + 1).trim();
              final attrs = segments.skip(1).map((s) => s.trim().toLowerCase());
              final expired = attrs.any(
                (a) => a == 'max-age=0' || a.startsWith('max-age=-'),
              );
              if (expired || value.isEmpty) {
                jar.remove(name);
              } else {
                jar[name] = value;
              }
            }
            final merged = jar.entries.map((e) => '${e.key}=${e.value}').join('; ');
            if (merged.isEmpty) {
              await _store.clearSessionCookie();
            } else {
              await _store.saveSessionCookie(merged);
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
    final s = err.toString().replaceFirst('Exception: ', '').trim();
    return s.isEmpty ? fallback : s;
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

  Future<McidItem?> fetchItemById(String itemId) async {
    try {
      final res = await _dio.get<Map<String, dynamic>>('/api/items/$itemId');
      if (res.data != null) return McidItem.fromJson(res.data!);
      return null;
    } catch (_) {
      return null;
    }
  }

  /// Selalu mengambil URL download dari respons server, atau fallback ke data item / endpoint detail.
  Future<String?> requestDownloadUrl(String itemId, {McidItem? item}) async {
    String url = '';
    try {
      final res = await _dio.post<Map<String, dynamic>>('/api/items/$itemId/download');
      final data = res.data;
      if (data != null) {
        url = McidItem.extractUrl(data);
      }
    } catch (_) {
      // Counter gagal bukan alasan memblokir download jika item sendiri punya link valid.
    }

    if (url.isEmpty && item != null) {
      url = item.link.isNotEmpty ? item.link : McidItem.extractUrl(item.raw);
    }
    if (url.isEmpty) {
      final fresh = await fetchItemById(itemId);
      if (fresh != null) {
        url = fresh.link.isNotEmpty ? fresh.link : McidItem.extractUrl(fresh.raw);
      }
    }
    return url.isNotEmpty ? url : null;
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
    final trimmedName = nama.trim();
    final res = await _dio.post<Map<String, dynamic>>(
      '/api/auth/register',
      data: {
        'username': username.trim(),
        'password': password,
        'displayName': trimmedName,
        'nama': trimmedName,
      },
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

  Future<void> sendMessage(String teks, {ChatMessage? replyTo}) async {
    await _dio.post<void>(
      '/api/chat/messages',
      data: {
        'teks': teks.trim(),
        if (replyTo != null)
          'replyTo': {
            'id': replyTo.id,
            'nama': replyTo.username,
            'teks': replyTo.teks,
          },
      },
    );
  }

  Future<void> updateAvatar(String avatarUrl) async {
    final clean = avatarUrl.trim();
    try {
      await _dio.patch<void>('/api/auth/me', data: {'avatar': clean, 'foto': clean});
    } catch (_) {
      await _dio.put<void>('/api/profile', data: {'avatar': clean, 'foto': clean});
    }
  }

  Future<List<McidItem>> fetchStudioItems() async {
    final res = await _dio.get<List<dynamic>>(
      '/api/items',
      queryParameters: const {'includeDrafts': '1'},
    );
    final data = res.data ?? const [];
    return data.whereType<Map<String, dynamic>>().map(McidItem.fromJson).toList();
  }

  Future<void> createItem(Map<String, dynamic> payload) async {
    await _dio.post<void>('/api/items', data: payload);
  }

  Future<void> updateItem(String id, Map<String, dynamic> payload) async {
    await _dio.put<void>('/api/items/$id', data: payload);
  }

  Future<void> deleteItem(String id) async {
    await _dio.delete<void>('/api/items/$id');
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
    final text = komentar.trim();
    await _dio.post<void>(
      '/api/items/$itemId/reviews',
      data: {'rating': rating, 'komentar': text, 'text': text, 'comment': text},
    );
  }

  Future<void> reportLink(String itemId, String alasan) async {
    final text = alasan.trim();
    await _dio.post<void>(
      '/api/items/$itemId/report-link',
      data: {'alasan': text, 'reason': text, 'note': text},
    );
  }

  Future<Set<String>> fetchBookmarkIds() async {
    try {
      final res = await _dio.get<dynamic>('/api/bookmarks');
      final list = res.data;
      if (list is List) {
        return list
            .map((e) => e is Map ? (e['id'] ?? e['itemId'] ?? '').toString() : e.toString())
            .where((id) => id.isNotEmpty)
            .toSet();
      }
      return const {};
    } catch (_) {
      return const {};
    }
  }

  Future<bool> isBookmarked(String itemId) async {
    final ids = await fetchBookmarkIds();
    return ids.contains(itemId);
  }

  Future<void> setBookmark(String itemId, bool save) async {
    if (save) {
      await _dio.post<void>('/api/bookmarks/$itemId');
    } else {
      await _dio.delete<void>('/api/bookmarks/$itemId');
    }
  }
}
