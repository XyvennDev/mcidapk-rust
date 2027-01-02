class AppConfig {
  static const String appName = 'Mcid Hub';
  static const String packageId = 'id.web.mcid.hub';
  static const String apiBaseUrl = String.fromEnvironment(
    'APP_URL',
    defaultValue: 'https://hub.mcid.web.id',
  );
  static const String githubRepo = 'XyvennDev/mcidapk-rust';
  static const String githubLatestReleaseApi =
      'https://api.github.com/repos/$githubRepo/releases/latest';
  static const List<String> categories = [
    'Semua',
    'Addon',
    'Map',
    'Texture Pack',
    'Resource Pack',
    'Skin',
    'Aplikasi',
    'Link',
  ];

  /// Resolves relative paths like `/uploads/...` against [apiBaseUrl].
  /// Returns empty string for empty or clearly invalid schemes.
  static String resolveUrl(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return '';
    if (trimmed.startsWith('data:image/')) return trimmed;
    if (trimmed.startsWith('//')) return 'https:$trimmed';
    if (trimmed.startsWith('/')) return '$apiBaseUrl$trimmed';
    final lower = trimmed.toLowerCase();
    if (lower.startsWith('https://')) return trimmed;
    if (lower.startsWith('http://')) {
      return 'https://${trimmed.substring(7)}';
    }
    return '';
  }

  static bool isDirectDownloadUrl(String raw) {
    final val = raw.trim().toLowerCase();
    if (val.isEmpty || (!val.startsWith('https://') && !val.startsWith('http://'))) {
      return false;
    }
    if (val.contains('mediafire.com')) return false;
    return val.contains('/dl/') ||
        RegExp(r'\.(mcaddon|mcpack|mcworld|zip|apk)(\?|#|\$)', caseSensitive: false).hasMatch(val) ||
        val.contains('backblazeb2.com') ||
        val.contains('tigris.dev') ||
        val.contains('storage.dev') ||
        val.contains('/releases/download/');
  }

  static bool isMemberRole(String role) => role.trim().toLowerCase() == 'member';

  static String authorPrefix(String role) => isMemberRole(role) ? 'Dari member' : 'Oleh';

  static String authorProfilePath(String username, String role) {
    final clean = username.trim().isEmpty ? 'admin' : username.trim();
    final encoded = Uri.encodeComponent(clean);
    return isMemberRole(role) ? '/member/$encoded' : '/creator/$encoded';
  }
}
