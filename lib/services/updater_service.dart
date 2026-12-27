import 'dart:io';
import 'dart:isolate';

import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../core/config.dart';
import '../core/rust_bridge.dart';
import '../models/models.dart';

Future<String> _hashInBackground(String path) =>
    Isolate.run(() => RustCore.instance.sha256File(path));

class UpdaterService {
  static const _channel = MethodChannel('${AppConfig.packageId}/updater');
  final Dio _dio = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(minutes: 3),
      headers: const {
        'Accept': 'application/vnd.github+json',
        'User-Agent': 'McidHub-APK/1.0.9 (Android; id.web.mcid.hub)',
        'Cache-Control': 'no-cache',
        'Pragma': 'no-cache',
      },
    ),
  );

  Future<String> currentVersion() async {
    final info = await PackageInfo.fromPlatform();
    return info.version;
  }

  /// Checks GitHub Releases API (with mandatory User-Agent), falls back to web /api/app/version.
  Future<ReleaseInfo?> checkForUpdate() async {
    final localVer = _normalizeVersion(await currentVersion());

    try {
      final res = await _dio.get<Map<String, dynamic>>(AppConfig.githubLatestReleaseApi);
      final data = res.data;
      if (data != null) {
        final parsed = _parseGithubRelease(data, localVer);
        if (parsed != null) return parsed;
      }
    } catch (_) {
      // Fall back to Mcid Hub web API if GitHub API is rate-limited or unreachable
    }

    final webRes = await _dio.get<Map<String, dynamic>>(
      '${AppConfig.apiBaseUrl}/api/app/version?refresh=1',
      options: Options(headers: const {
        'Accept': 'application/json',
        'Cache-Control': 'no-cache',
        'Pragma': 'no-cache',
      }),
    );
    final w = webRes.data;
    if (w == null) return null;

    final remoteVer = _normalizeVersion((w['version'] ?? w['tag'] ?? '').toString());
    if (remoteVer.isEmpty || !_isNewer(remoteVer, localVer)) {
      return null;
    }

    final apkUrl = (w['downloadUrl'] ??
            w['apkUrl'] ??
            'https://github.com/${AppConfig.githubRepo}/releases/download/v$remoteVer/mcidhub-v$remoteVer.apk')
        .toString();
    if (RustCore.instance.validateUrl(apkUrl) == null) return null;

    return ReleaseInfo(
      version: remoteVer,
      tagName: 'v$remoteVer',
      notes: (w['changelog'] ?? w['notes'] ?? w['body'] ?? 'Pembaruan performa dan stabilitas.').toString(),
      apkUrl: apkUrl,
      checksumUrl: 'https://github.com/${AppConfig.githubRepo}/releases/download/v$remoteVer/mcidhub-v$remoteVer.apk.sha256',
      sizeBytes: (w['sizeBytes'] is num) ? (w['sizeBytes'] as num).toInt() : 0,
    );
  }

  ReleaseInfo? _parseGithubRelease(Map<String, dynamic> data, String localVer) {
    final tag = (data['tag_name'] ?? '').toString();
    final remoteVer = _normalizeVersion(tag);
    if (remoteVer.isEmpty || !_isNewer(remoteVer, localVer)) {
      return null;
    }

    final assets = (data['assets'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .toList();

    Map<String, dynamic>? apkAsset;
    Map<String, dynamic>? shaAsset;
    for (final a in assets) {
      final name = (a['name'] ?? '').toString().toLowerCase();
      if (name == 'mcidhub-v${remoteVer.toLowerCase()}.apk') {
        apkAsset ??= a;
      }
      if (name == 'mcidhub-v${remoteVer.toLowerCase()}.apk.sha256') {
        shaAsset ??= a;
      }
    }

    final apkUrl = apkAsset?['browser_download_url']?.toString() ?? '';
    if (RustCore.instance.validateUrl(apkUrl) == null) return null;

    return ReleaseInfo(
      version: remoteVer,
      tagName: tag,
      notes: (data['body'] ?? 'Pembaruan performa dan stabilitas.').toString(),
      apkUrl: apkUrl,
      checksumUrl: shaAsset?['browser_download_url']?.toString(),
      sizeBytes: (apkAsset?['size'] is num) ? (apkAsset!['size'] as num).toInt() : 0,
    );
  }

  Future<Directory> _getUpdatesDir() async {
    try {
      final nativePath = await _channel.invokeMethod<String>('getUpdatesCacheDir');
      if (nativePath != null && nativePath.trim().isNotEmpty) {
        final dir = Directory(nativePath);
        if (!dir.existsSync()) dir.createSync(recursive: true);
        return dir;
      }
    } catch (_) {
      // Fallback for non-Android test environments only
    }
    final fallback = Directory('${Directory.systemTemp.parent.path}/cache/updates');
    if (!fallback.existsSync()) fallback.createSync(recursive: true);
    return fallback;
  }

  /// Downloads APK into app cache/updates/ and strictly verifies SHA-256 (fail-closed).
  Future<String> downloadAndVerify(
    ReleaseInfo info, {
    required void Function(double progress, String status) onProgress,
  }) async {
    if (RustCore.instance.validateUrl(info.apkUrl) == null) {
      throw Exception('URL unduhan update tidak valid atau tidak aman.');
    }
    onProgress(0.02, 'Menyiapkan unduhan...');
    final updateDir = await _getUpdatesDir();
    final safeVersion = info.version.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
    final apkFile = File('${updateDir.path}/mcidhub-v$safeVersion.apk');
    if (apkFile.existsSync()) {
      apkFile.deleteSync();
    }

    await _dio.download(
      info.apkUrl,
      apkFile.path,
      onReceiveProgress: (received, total) {
        if (total > 0) {
          onProgress(received / total, 'Mengunduh update...');
        }
      },
    );

    if (info.checksumUrl == null ||
        RustCore.instance.validateUrl(info.checksumUrl!) == null) {
      if (apkFile.existsSync()) apkFile.deleteSync();
      throw Exception('File verifikasi SHA-256 tidak tersedia. Update dibatalkan demi keamanan.');
    }

    onProgress(1.0, 'Memverifikasi SHA-256 via Rust...');
    final res = await _dio.get<String>(info.checksumUrl!);
    final expected = (res.data ?? '').trim().split(RegExp(r'\s+')).first.toLowerCase();
    final isHex64 = RegExp(r'^[0-9a-f]{64}$');
    if (!isHex64.hasMatch(expected)) {
      if (apkFile.existsSync()) apkFile.deleteSync();
      throw Exception('Checksum SHA-256 rusak atau tidak valid. Update dibatalkan.');
    }
    final actual = (await _hashInBackground(apkFile.path)).toLowerCase();
    if (!isHex64.hasMatch(actual)) {
      if (apkFile.existsSync()) apkFile.deleteSync();
      throw Exception('Modul verifikasi keamanan Rust gagal membaca file APK.');
    }
    if (expected != actual) {
      if (apkFile.existsSync()) apkFile.deleteSync();
      throw Exception('Verifikasi SHA-256 gagal. File update dibatalkan demi keamanan.');
    }

    return apkFile.path;
  }

  Future<void> requestNotificationPermission() async {
    try {
      await _channel.invokeMethod<bool>('requestNotificationPermission');
    } catch (_) {}
  }

  Future<void> installApk(String path) async {
    await _channel.invokeMethod<bool>('installApk', {'path': path});
  }


  String formatUpdaterError(Object err) {
    if (err is PlatformException) {
      if (err.code == 'PERMISSION_REQUIRED') {
        return 'Izinkan instalasi dari sumber ini, lalu kembali dan tekan Pasang Sekarang.';
      }
      return err.message ?? 'Gagal membuka installer aplikasi.';
    }
    final raw = err.toString().replaceFirst('Exception: ', '').trim();
    if (raw.contains('PERMISSION_REQUIRED')) {
      return 'Izinkan instalasi dari sumber ini, lalu kembali dan tekan Pasang Sekarang.';
    }
    return raw.isEmpty ? 'Terjadi kesalahan saat memperbarui aplikasi.' : raw;
  }

  Future<void> showProgressNotification({
    required String title,
    required String body,
    required int progress,
    bool ongoing = true,
  }) async {
    try {
      await _channel.invokeMethod<bool>('showUpdateNotification', {
        'title': title,
        'body': body,
        'progress': progress.clamp(0, 100),
        'ongoing': ongoing,
      });
    } catch (_) {}
  }

  Future<void> cancelProgressNotification() async {
    try {
      await _channel.invokeMethod<bool>('cancelUpdateNotification');
    } catch (_) {}
  }

  String _normalizeVersion(String v) => v.trim().replaceFirst(RegExp(r'^[vV]'), '').split('+').first;

  bool _isNewer(String remote, String local) {
    final rParts = remote.split('.').map((e) => int.tryParse(e) ?? 0).toList();
    final lParts = local.split('.').map((e) => int.tryParse(e) ?? 0).toList();
    final maxLen = rParts.length > lParts.length ? rParts.length : lParts.length;
    for (var i = 0; i < maxLen; i++) {
      final r = i < rParts.length ? rParts[i] : 0;
      final l = i < lParts.length ? lParts[i] : 0;
      if (r > l) return true;
      if (r < l) return false;
    }
    return false;
  }
}
