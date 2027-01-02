import 'dart:async';
import 'dart:io';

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
              'User-Agent': 'McidHub-APK/1.1.0 (Android)',
              'X-Mcid-Client': 'android',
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
          await _mergeSetCookies(response.headers['set-cookie']);
          handler.next(response);
        },
        onError: (err, handler) async {
          final status = err.response?.statusCode;
          final path = err.requestOptions.path;
          final retried = err.requestOptions.extra['_retriedAuth'] == true;
          final isAuthEndpoint = path.contains('/api/auth/login') ||
              path.contains('/api/auth/register') ||
              path.contains('/api/auth/refresh') ||
              path.contains('/api/auth/2fa/verify-login') ||
              path.contains('/api/auth/login/verify-device');

          if (status == 401 && !retried && !isAuthEndpoint) {
            final existingCookie = await _store.readSessionCookie();
            if (existingCookie != null && existingCookie.isNotEmpty) {
              final refreshed = await _refreshSessionOnce();
              if (refreshed) {
                final req = err.requestOptions;
                req.extra['_retriedAuth'] = true;
                final newCookie = await _store.readSessionCookie();
                if (newCookie != null && newCookie.isNotEmpty) {
                  req.headers['Cookie'] = newCookie;
                }
                try {
                  final retryRes = await _dio.fetch<dynamic>(req);
                  handler.resolve(retryRes);
                  return;
                } catch (_) {
                  // Fall through to original error
                }
              }
            }
          }
          handler.next(err);
        },
      ),
    );
  }

  final SecureStore _store;
  final Dio _dio;
  Dio get rawDio => _dio;

  Future<bool>? _refreshFuture;

  Future<void> _mergeSetCookies(List<String>? setCookies) async {
    if (setCookies == null || setCookies.isEmpty) return;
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

  Future<bool> _refreshSessionOnce() {
    if (_refreshFuture != null) return _refreshFuture!;
    final future = () async {
      try {
        final res = await _dio.post<Map<String, dynamic>>('/api/auth/refresh');
        return res.statusCode == 200;
      } catch (_) {
        return false;
      } finally {
        _refreshFuture = null;
      }
    }();
    _refreshFuture = future;
    return future;
  }

  bool isOfflineError(Object err) {
    if (err is SocketException) return true;
    if (err is DioException) {
      if (err.type == DioExceptionType.connectionError ||
          err.type == DioExceptionType.connectionTimeout ||
          err.type == DioExceptionType.sendTimeout ||
          err.type == DioExceptionType.receiveTimeout) {
        return true;
      }
      if (err.error is SocketException) return true;
      final msg = (err.message ?? '').toLowerCase();
      if (msg.contains('failed host lookup') ||
          msg.contains('network is unreachable') ||
          msg.contains('connection refused') ||
          msg.contains('socketexception')) {
        return true;
      }
    }
    return false;
  }

  String extractError(Object err, {String fallback = 'Terjadi kesalahan jaringan.'}) {
    if (isOfflineError(err)) {
      return 'Tidak ada koneksi internet. Sambungkan ke Wi-Fi atau data seluler lalu coba lagi.';
    }
    if (err is DioException) {
      final data = err.response?.data;
      if (data is Map && data['error'] != null) {
        return data['error'].toString();
      }
      final code = err.response?.statusCode;
      if (code == 429) return 'Terlalu banyak percobaan. Tunggu sebentar.';
      if (code == 503) return 'Server sedang mode maintenance.';
      if (code == 401) {
        return err.requestOptions.path.contains('/api/auth/login')
            ? 'Username atau password salah.'
            : 'Silakan masuk dulu untuk melanjutkan.';
      }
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
      final res = await _dio.get<Map<String, dynamic>>('/api/items/${Uri.encodeComponent(itemId)}');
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
      final res = await _dio.post<Map<String, dynamic>>('/api/items/${Uri.encodeComponent(itemId)}/download');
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
      final res = await _dio.get<dynamic>('/api/items/${Uri.encodeComponent(itemId)}/reviews');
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

  Future<void> replyReview(String itemId, String reviewUserId, String reply) async {
    final clean = reply.trim();
    await _dio.post<void>(
      '/api/items/${Uri.encodeComponent(itemId)}/reviews/reply',
      data: {
        'userId': reviewUserId.trim(),
        'reply': clean,
        'balasan': clean,
      },
    );
  }

  Future<AuthProvidersInfo> fetchAuthProviders() async {
    try {
      final res = await _dio.get<Map<String, dynamic>>('/api/auth/providers');
      if (res.data != null) return AuthProvidersInfo.fromJson(res.data!);
    } catch (_) {}
    return const AuthProvidersInfo();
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

  Future<LoginResult> loginWithChallenge(String username, String password) async {
    final res = await _dio.post<Map<String, dynamic>>(
      '/api/auth/login',
      data: {'username': username.trim(), 'password': password},
    );
    final data = res.data ?? const {};
    if (data['requires2fa'] == true) {
      return LoginResult(
        requires2fa: true,
        pendingToken: (data['pendingToken'] ?? '').toString(),
      );
    }
    if (data['requiresNewDeviceOtp'] == true) {
      return LoginResult(
        requiresNewDeviceOtp: true,
        hasPasskey: data['hasPasskey'] == true,
        pendingToken: (data['pendingToken'] ?? '').toString(),
        deviceHint: (data['deviceHint'] ?? '').toString(),
      );
    }
    final u = data['user'];
    if (u is Map<String, dynamic>) {
      return LoginResult(user: McidUser.fromJson(u));
    }
    throw Exception('Respons login tidak valid.');
  }

  Future<McidUser> login(String username, String password) async {
    final r = await loginWithChallenge(username, password);
    if (r.user != null) return r.user!;
    throw Exception('Akun memerlukan verifikasi tambahan.');
  }

  Future<McidUser> verify2faLogin(
    String pendingToken,
    String code, {
    bool isRecovery = false,
  }) async {
    final res = await _dio.post<Map<String, dynamic>>(
      '/api/auth/2fa/verify-login',
      data: {
        'pendingToken': pendingToken.trim(),
        'code': code.trim(),
        'isRecovery': isRecovery,
      },
    );
    final u = res.data?['user'];
    if (u is Map<String, dynamic>) return McidUser.fromJson(u);
    throw Exception('Respons verifikasi 2FA tidak valid.');
  }

  Future<McidUser> verifyNewDeviceOtp(String pendingToken, String code) async {
    final res = await _dio.post<Map<String, dynamic>>(
      '/api/auth/login/verify-device',
      data: {
        'pendingToken': pendingToken.trim(),
        'code': code.trim(),
      },
    );
    final u = res.data?['user'];
    if (u is Map<String, dynamic>) return McidUser.fromJson(u);
    throw Exception('Respons verifikasi perangkat tidak valid.');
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
    } catch (_) {
      // Logout lokal tetap jalan saat offline.
    } finally {
      await _store.clearSessionCookie();
    }
  }

  Future<List<SitePopup>> fetchPopups() async {
    try {
      final res = await _dio.get<Map<String, dynamic>>('/api/popups');
      final list = res.data?['items'];
      if (list is List) {
        return list
            .whereType<Map<String, dynamic>>()
            .map(SitePopup.fromJson)
            .where((p) => p.active && p.id.isNotEmpty)
            .toList();
      }
    } catch (_) {}
    return const [];
  }

  Future<Map<String, List<LeaderboardEntry>>> fetchLeaderboard() async {
    final res = await _dio.get<Map<String, dynamic>>('/api/leaderboard');
    final data = res.data ?? const {};
    List<LeaderboardEntry> parseList(dynamic raw) {
      if (raw is! List) return const [];
      return raw
          .whereType<Map<String, dynamic>>()
          .map(LeaderboardEntry.fromJson)
          .toList();
    }

    return {
      'creators': parseList(data['creators'] ?? data['topCreators'] ?? data['items']),
      'members': parseList(data['members'] ?? data['topMembers'] ?? data['users']),
    };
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

  Future<void> deleteMessage(String id) async {
    final cleanId = id.trim();
    if (!RegExp(r'^[a-zA-Z0-9_-]+$').hasMatch(cleanId)) {
      throw Exception('ID pesan tidak valid.');
    }
    await _dio.delete<void>('/api/chat/messages/$cleanId');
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
    final res = await _dio.get<dynamic>('/api/studio');
    final body = res.data;
    final List<dynamic> list;
    if (body is Map && body['items'] is List) {
      list = body['items'] as List<dynamic>;
    } else if (body is List) {
      list = body;
    } else {
      list = const [];
    }
    return list.whereType<Map<String, dynamic>>().map(McidItem.fromJson).toList();
  }

  Future<void> createItem(Map<String, dynamic> payload) async {
    await _dio.post<void>('/api/studio/items', data: payload);
  }

  Future<void> updateItem(String id, Map<String, dynamic> payload) async {
    await _dio.put<void>('/api/studio/items/${Uri.encodeComponent(id)}', data: payload);
  }

  Future<void> deleteItem(String id) async {
    await _dio.delete<void>('/api/studio/items/${Uri.encodeComponent(id)}');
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
    await _dio.post<void>('/api/requests/${Uri.encodeComponent(id)}/upvote');
  }

  Future<void> submitReview(String itemId, int rating, String komentar) async {
    final text = komentar.trim();
    await _dio.post<void>(
      '/api/items/${Uri.encodeComponent(itemId)}/reviews',
      data: {'rating': rating, 'komentar': text, 'text': text, 'comment': text},
    );
  }

  Future<void> reportLink(String itemId, String alasan) async {
    final text = alasan.trim();
    await _dio.post<void>(
      '/api/items/${Uri.encodeComponent(itemId)}/report-link',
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
    } on DioException {
      rethrow;
    }
  }

  Future<bool> isBookmarked(String itemId) async {
    final ids = await fetchBookmarkIds().catchError((Object _) => <String>{});
    return ids.contains(itemId);
  }

  Future<void> setBookmark(String itemId, bool save) async {
    if (save) {
      await _dio.post<void>('/api/bookmarks/${Uri.encodeComponent(itemId)}');
    } else {
      await _dio.delete<void>('/api/bookmarks/${Uri.encodeComponent(itemId)}');
    }
  }

  Future<MaintenanceInfo> fetchMaintenance() async {
    try {
      final res = await _dio.get<Map<String, dynamic>>('/api/maintenance');
      if (res.data != null) return MaintenanceInfo.fromJson(res.data!);
    } catch (_) {}
    return const MaintenanceInfo();
  }

  Future<Map<String, dynamic>> fetchAdminUsersPage({
    int page = 1,
    int limit = 15,
    String q = '',
    String role = 'all',
    String email = 'all',
  }) async {
    final res = await _dio.get<Map<String, dynamic>>(
      '/api/users',
      queryParameters: {
        'page': page,
        'limit': limit,
        if (q.trim().isNotEmpty) 'q': q.trim(),
        if (role != 'all') 'role': role,
        if (email != 'all') 'email': email,
      },
    );
    return res.data ?? const <String, dynamic>{'items': <dynamic>[], 'page': 1, 'totalPages': 1, 'total': 0};
  }

  Future<List<Map<String, dynamic>>> fetchSubmissions() async {
    final res = await _dio.get<dynamic>('/api/submissions');
    final data = res.data;
    if (data is List) return data.whereType<Map<String, dynamic>>().toList();
    return const [];
  }

  Future<void> approveSubmission(String id) async {
    await _dio.post<void>('/api/submissions/${Uri.encodeComponent(id)}/approve');
  }

  Future<void> rejectSubmission(String id, String note) async {
    await _dio.post<void>(
      '/api/submissions/${Uri.encodeComponent(id)}/reject',
      data: {'note': note.trim()},
    );
  }

  Future<List<Map<String, dynamic>>> fetchStorageAccounts() async {
    final res = await _dio.get<Map<String, dynamic>>('/api/admin/storage/accounts');
    final list = res.data?['accounts'];
    if (list is List) return list.whereType<Map<String, dynamic>>().toList();
    return const [];
  }

  Future<List<Map<String, dynamic>>> fetchStorageEnvStatus() async {
    final res = await _dio.get<Map<String, dynamic>>('/api/admin/storage/status');
    final list = res.data?['providers'];
    if (list is List) return list.whereType<Map<String, dynamic>>().toList();
    return const [];
  }

  Future<Map<String, dynamic>> checkStorageUsage(String targetId) async {
    final res = await _dio.post<Map<String, dynamic>>(
      '/api/admin/storage/usage',
      data: {'accountId': targetId, 'provider': targetId},
    );
    return res.data ?? const {'ok': false};
  }

  Future<Map<String, dynamic>> checkStorageConnection(String targetId) async {
    final res = await _dio.post<Map<String, dynamic>>(
      '/api/admin/storage/check',
      data: {'accountId': targetId, 'provider': targetId},
    );
    return res.data ?? const {'ok': false};
  }
}
