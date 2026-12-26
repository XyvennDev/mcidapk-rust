import 'dart:convert';
import 'dart:typed_data';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';

import '../core/config.dart';

/// Resolves relative, protocol-relative, data-URI (base64), and HTTPS image URLs reliably.
class SmartImage extends StatelessWidget {
  const SmartImage({
    super.key,
    required this.url,
    this.category = 'Addon',
    this.fit = BoxFit.cover,
  });

  final String url;
  final String category;
  final BoxFit fit;

  static String? normalizeUrl(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return null;
    if (trimmed.startsWith('data:image/')) return trimmed;
    if (trimmed.startsWith('//')) return 'https:$trimmed';
    if (trimmed.startsWith('/')) return '${AppConfig.apiBaseUrl}$trimmed';
    if (trimmed.startsWith('http://')) {
      return trimmed.replaceFirst('http://', 'https://');
    }
    if (trimmed.startsWith('https://')) return trimmed;
    if (!trimmed.contains(' ')) return '${AppConfig.apiBaseUrl}/$trimmed';
    return null;
  }

  static Uint8List? _decodeDataUri(String dataUri) {
    final idx = dataUri.indexOf(',');
    if (idx == -1) return null;
    try {
      final b64 = dataUri.substring(idx + 1).replaceAll(RegExp(r'\s+'), '');
      return base64Decode(b64);
    } catch (_) {
      return null;
    }
  }

  IconData _categoryIcon() {
    switch (category.toLowerCase()) {
      case 'map':
        return Icons.map_rounded;
      case 'texture pack':
        return Icons.palette_rounded;
      case 'skin':
        return Icons.face_rounded;
      case 'aplikasi':
        return Icons.apps_rounded;
      case 'link':
        return Icons.link_rounded;
      default:
        return Icons.extension_rounded;
    }
  }

  Widget _fallback(ColorScheme cs) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            cs.primary.withValues(alpha: 0.28),
            cs.surfaceContainerHighest.withValues(alpha: 0.55),
          ],
        ),
      ),
      child: Center(
        child: Icon(_categoryIcon(), size: 32, color: cs.primary),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final resolved = normalizeUrl(url);
    if (resolved == null) return _fallback(cs);

    if (resolved.startsWith('data:image/')) {
      final bytes = _decodeDataUri(resolved);
      if (bytes == null || bytes.isEmpty) return _fallback(cs);
      return Image.memory(
        bytes,
        fit: fit,
        gaplessPlayback: true,
        errorBuilder: (_, _, _) => _fallback(cs),
      );
    }

    return CachedNetworkImage(
      imageUrl: resolved,
      fit: fit,
      fadeInDuration: const Duration(milliseconds: 220),
      httpHeaders: const {
        'User-Agent': 'McidHubMobile/1.0.3 (Android)',
        'Referer': '${AppConfig.apiBaseUrl}/',
      },
      placeholder: (_, _) => DecoratedBox(
        decoration: BoxDecoration(
          color: cs.surfaceContainerHighest.withValues(alpha: 0.45),
        ),
      ),
      errorWidget: (_, _, _) => _fallback(cs),
    );
  }
}
