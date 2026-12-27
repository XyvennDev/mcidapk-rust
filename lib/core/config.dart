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
}
