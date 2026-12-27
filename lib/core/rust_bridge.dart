import 'dart:convert';
import 'dart:ffi';
import 'dart:io';
import 'dart:isolate';

import 'package:ffi/ffi.dart';

typedef _FreeStringNative = Void Function(Pointer<Utf8>);
typedef _FreeStringDart = void Function(Pointer<Utf8>);
typedef _NoArgStringNative = Pointer<Utf8> Function();
typedef _NoArgStringDart = Pointer<Utf8> Function();
typedef _OneArgStringNative = Pointer<Utf8> Function(Pointer<Utf8>);
typedef _OneArgStringDart = Pointer<Utf8> Function(Pointer<Utf8>);
typedef _RankItemsNative = Pointer<Utf8> Function(
  Pointer<Utf8>,
  Pointer<Utf8>,
  Pointer<Utf8>,
);
typedef _RankItemsDart = Pointer<Utf8> Function(
  Pointer<Utf8>,
  Pointer<Utf8>,
  Pointer<Utf8>,
);

/// Thin, safe Dart FFI wrapper around Rust `libmcid_core.so`.
class RustCore {
  RustCore._() {
    try {
      if (Platform.isAndroid || Platform.isLinux) {
        final lib = DynamicLibrary.open('libmcid_core.so');
        _freeString = lib.lookupFunction<_FreeStringNative, _FreeStringDart>(
          'mcid_free_string',
        );
        _version = lib.lookupFunction<_NoArgStringNative, _NoArgStringDart>(
          'mcid_core_version',
        );
        _sha256File = lib.lookupFunction<_OneArgStringNative, _OneArgStringDart>(
          'mcid_sha256_file',
        );
        _validateUrl = lib.lookupFunction<_OneArgStringNative, _OneArgStringDart>(
          'mcid_validate_url',
        );
        _rankItems = lib.lookupFunction<_RankItemsNative, _RankItemsDart>(
          'mcid_rank_items',
        );
        _cleanMd = lib.lookupFunction<_OneArgStringNative, _OneArgStringDart>(
          'mcid_clean_changelog_md',
        );
        _available = true;
      }
    } catch (_) {
      _available = false;
    }
  }

  static final RustCore instance = RustCore._();

  bool _available = false;
  bool get isAvailable => _available;

  late final _FreeStringDart _freeString;
  late final _NoArgStringDart _version;
  late final _OneArgStringDart _sha256File;
  late final _OneArgStringDart _validateUrl;
  late final _RankItemsDart _rankItems;
  late final _OneArgStringDart _cleanMd;

  String _consume(Pointer<Utf8> ptr) {
    if (ptr == nullptr) return '';
    try {
      return ptr.toDartString();
    } finally {
      _freeString(ptr);
    }
  }

  String coreVersion() {
    if (!_available) return 'dart-fallback';
    return _consume(_version());
  }

  /// Streaming SHA-256 hex digest computed in Rust.
  String sha256File(String filePath) {
    if (!_available) return '';
    final p = filePath.toNativeUtf8();
    try {
      return _consume(_sha256File(p));
    } finally {
      calloc.free(p);
    }
  }

  /// Runs Rust SHA-256 hashing off the UI thread via [Isolate.run].
  Future<String> sha256FileAsync(String filePath) =>
      Isolate.run(() => RustCore.instance.sha256File(filePath));

  /// Strictly validates external URL (HTTPS only, public host, no userinfo).
  String? validateUrl(String rawUrl) {
    final trimmed = rawUrl.trim();
    if (trimmed.isEmpty || trimmed.length > 2048) return null;
    if (_available) {
      final p = trimmed.toNativeUtf8();
      try {
        final out = _consume(_validateUrl(p));
        return out.isEmpty ? null : out;
      } finally {
        calloc.free(p);
      }
    }
    if (trimmed.contains('\\') || RegExp(r'[\s\x00-\x1f]').hasMatch(trimmed)) {
      return null;
    }
    final uri = Uri.tryParse(trimmed);
    if (uri == null || uri.scheme.toLowerCase() != 'https') return null;
    if (uri.userInfo.isNotEmpty) return null;
    final host = uri.host.toLowerCase();
    if (host.isEmpty ||
        !host.contains('.') ||
        host.startsWith('.') ||
        host.endsWith('.') ||
        host.contains('..') ||
        host == 'localhost' ||
        host.endsWith('.localhost') ||
        host.endsWith('.local') ||
        host == '127.0.0.1' ||
        host == '0.0.0.0' ||
        host.startsWith('10.') ||
        host.startsWith('192.168.') ||
        RegExp(r'^172\.(1[6-9]|2\d|3[0-1])\.').hasMatch(host) ||
        host.split('.').every((seg) =>
            seg.isNotEmpty &&
            (RegExp(r'^\d+$').hasMatch(seg) ||
                seg.startsWith('0x')))) {
      return null;
    }
    return trimmed;
  }

  /// Ranks catalog items using Rust core; falls back safely to Dart if unavailable.
  List<String> rankItemIds(
    List<Map<String, dynamic>> rawItems,
    String query,
    String category,
  ) {
    if (_available) {
      final j = jsonEncode(rawItems).toNativeUtf8();
      final q = query.toNativeUtf8();
      final c = category.toNativeUtf8();
      try {
        final res = _consume(_rankItems(j, q, c));
        final parsed = jsonDecode(res);
        if (parsed is List) {
          return parsed.map((e) => e.toString()).toList();
        }
      } catch (_) {
        // Fall through to Dart fallback
      } finally {
        calloc.free(j);
        calloc.free(q);
        calloc.free(c);
      }
    }

    final q = query.trim().toLowerCase();
    final cat = category.trim().toLowerCase();
    return rawItems.where((m) {
      final itemCat = (m['kategori'] ?? '').toString().toLowerCase();
      if (cat.isNotEmpty && cat != 'semua' && itemCat != cat) return false;
      if (q.isEmpty) return true;
      final hay = '${m['judul'] ?? ''} ${m['desk'] ?? ''}'.toLowerCase();
      return hay.contains(q);
    }).map((m) => (m['id'] ?? '').toString()).toList();
  }

  /// Normalizes GitHub changelog markdown using Rust core; safe Dart fallback.
  String cleanChangelogMd(String raw) {
    if (_available) {
      final p = raw.toNativeUtf8();
      try {
        return _consume(_cleanMd(p));
      } finally {
        calloc.free(p);
      }
    }
    return raw
        .replaceAll('\r\n', '\n')
        .split('\n')
        .where((line) {
          final l = line.trim().toLowerCase();
          return !l.startsWith('**full changelog**:') && !l.startsWith('full changelog:');
        })
        .join('\n')
        .trim();
  }
}
