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
  static const String apkAssetName = 'mcidhub-latest.apk';
  static const String apkChecksumAssetName = 'mcidhub-latest.apk.sha256';
  static const List<String> categories = [
    'Semua',
    'Addon',
    'Map',
    'Texture Pack',
    'Skin',
    'Aplikasi',
    'Link',
  ];
}
