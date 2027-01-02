import '../core/config.dart';

class McidItem {
  const McidItem({
    required this.id,
    required this.judul,
    required this.kategori,
    required this.desk,
    required this.gambar,
    required this.versi,
    required this.ukuran,
    required this.changelog,
    required this.compat,
    required this.screenshots,
    required this.downloads,
    required this.ratingAvg,
    required this.ratingCount,
    required this.featured,
    required this.safeVerified,
    required this.authorName,
    this.authorAvatar = '',
    this.authorRole = 'member',
    this.authorVerifiedBadge = 'none',
    this.authorLevel = 1,
    required this.tags,
    required this.link,
    this.storageProvider = 'external',
    this.storageKey = '',
    this.coverStorageProvider = '',
    this.coverStorageKey = '',
    required this.raw,
  });

  final String id;
  final String judul;
  final String kategori;
  final String desk;
  final String gambar;
  final String versi;
  final String ukuran;
  final String changelog;
  final List<String> compat;
  final List<String> screenshots;
  final int downloads;
  final double ratingAvg;
  final int ratingCount;
  final bool featured;
  final bool safeVerified;
  final String authorName;
  final String authorAvatar;
  final String authorRole;
  final String authorVerifiedBadge;
  final int authorLevel;
  final List<String> tags;
  final String link;
  final String storageProvider;
  final String storageKey;
  final String coverStorageProvider;
  final String coverStorageKey;
  final Map<String, dynamic> raw;

  static String extractUrl(Map<String, dynamic> map) {
    for (final key in const ['downloadUrl', 'linkDownload', 'link', 'url', 'download_url']) {
      final v = map[key]?.toString().trim() ?? '';
      if (v.isNotEmpty) return v;
    }
    return '';
  }

  factory McidItem.fromJson(Map<String, dynamic> json) {
    List<String> toStrList(dynamic v) =>
        v is List ? v.map((e) => e.toString()).where((e) => e.trim().isNotEmpty).toList() : const [];

    final desc = (json['desk'] ?? json['deskripsi'] ?? json['description'] ?? '').toString().trim();
    final dlLink = extractUrl(json);

    return McidItem(
      id: (json['id'] ?? '').toString(),
      judul: (json['judul'] ?? json['title'] ?? 'Tanpa Judul').toString(),
      kategori: (json['kategori'] ?? json['category'] ?? 'Addon').toString(),
      desk: desc,
      gambar: (json['gambar'] ?? json['image'] ?? json['icon'] ?? '').toString(),
      versi: (json['versi'] ?? json['version'] ?? '').toString(),
      ukuran: (json['ukuran'] ?? json['size'] ?? '').toString(),
      changelog: (json['changelog'] ?? '').toString(),
      compat: toStrList(json['compat']),
      screenshots: toStrList(json['screenshots']),
      downloads: (json['downloads'] is num) ? (json['downloads'] as num).toInt() : 0,
      ratingAvg: (json['ratingAvg'] is num) ? (json['ratingAvg'] as num).toDouble() : 0.0,
      ratingCount: (json['ratingCount'] is num) ? (json['ratingCount'] as num).toInt() : 0,
      featured: json['featured'] == true,
      safeVerified: json['safeVerified'] == true,
      authorName: (json['author'] ?? json['authorUsername'] ?? json['creator'] ?? 'Mcid Hub').toString(),
      authorAvatar: AppConfig.resolveUrl(
        (json['authorInfo'] is Map ? json['authorInfo']['avatar'] : null)?.toString() ??
            (json['authorAvatar'] ?? json['avatar'] ?? '').toString(),
      ),
      authorRole: (json['authorInfo'] is Map ? json['authorInfo']['role'] : null)?.toString() ??
          (json['authorRole'] ?? 'member').toString(),
      authorVerifiedBadge:
          (json['authorInfo'] is Map ? json['authorInfo']['verifiedBadge'] : null)?.toString() ??
              (json['verifiedBadge'] ?? 'none').toString(),
      authorLevel: (json['authorInfo'] is Map && json['authorInfo']['level'] is num)
          ? (json['authorInfo']['level'] as num).toInt()
          : 1,
      tags: toStrList(json['tags']),
      link: dlLink,
      storageProvider: (json['storageProvider'] ?? 'external').toString(),
      storageKey: (json['storageKey'] ?? '').toString(),
      coverStorageProvider: (json['coverStorageProvider'] ?? '').toString(),
      coverStorageKey: (json['coverStorageKey'] ?? '').toString(),
      raw: json,
    );
  }
}

class McidUser {
  const McidUser({
    required this.id,
    required this.username,
    required this.displayName,
    required this.role,
    this.avatar = '',
    this.verifiedBadge = 'none',
    this.level = 1,
  });

  final String id;
  final String username;
  final String displayName;
  final String role;
  final String avatar;
  final String verifiedBadge;
  final int level;

  factory McidUser.fromJson(Map<String, dynamic> json) {
    final rawAv = (json['avatar'] ?? json['foto'] ?? json['photoUrl'] ?? json['pp'] ?? '').toString();
    return McidUser(
      id: (json['id'] ?? '').toString(),
      username: (json['username'] ?? '').toString(),
      displayName: (json['nama'] ?? json['displayName'] ?? json['username'] ?? '').toString(),
      role: (json['role'] ?? 'member').toString(),
      avatar: AppConfig.resolveUrl(rawAv),
      verifiedBadge: (json['verifiedBadge'] ?? json['verified_badge'] ?? 'none').toString(),
      level: json['level'] is num ? (json['level'] as num).toInt() : 1,
    );
  }
}

String formatWibTime(dynamic ts) {
  if (ts == null) return '';
  final numVal = ts is num ? ts.toInt() : int.tryParse(ts.toString()) ?? 0;
  if (numVal <= 0) return '';
  final wib = DateTime.fromMillisecondsSinceEpoch(numVal, isUtc: true).add(const Duration(hours: 7));
  final hh = wib.hour.toString().padLeft(2, '0');
  final mm = wib.minute.toString().padLeft(2, '0');
  return '$hh:$mm WIB';
}

String formatWibDate(dynamic ts) {
  if (ts == null) return '';
  final numVal = ts is num ? ts.toInt() : int.tryParse(ts.toString()) ?? 0;
  if (numVal <= 0) return '';
  final wib = DateTime.fromMillisecondsSinceEpoch(numVal, isUtc: true).add(const Duration(hours: 7));
  final d = wib.day.toString().padLeft(2, '0');
  const months = ['Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', 'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'];
  final mo = months[(wib.month - 1).clamp(0, 11)];
  return '$d $mo ${wib.year}';
}

String formatWibDayHeader(int createdAtMs) {
  if (createdAtMs <= 0) return '';
  final nowWib = DateTime.now().toUtc().add(const Duration(hours: 7));
  final msgWib = DateTime.fromMillisecondsSinceEpoch(createdAtMs, isUtc: true).add(const Duration(hours: 7));
  final today = DateTime(nowWib.year, nowWib.month, nowWib.day);
  final msgDay = DateTime(msgWib.year, msgWib.month, msgWib.day);
  final diff = today.difference(msgDay).inDays;
  if (diff == 0) return 'Hari Ini';
  if (diff == 1) return 'Kemarin';
  return formatWibDate(createdAtMs);
}

class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.username,
    required this.teks,
    required this.waktu,
    required this.role,
    this.avatar = '',
    this.verifiedBadge = 'none',
    this.level = 1,
    this.createdAtMs = 0,
    this.replyToId = '',
    this.replyToName = '',
    this.replyToText = '',
  });

  final String id;
  final String username;
  final String teks;
  final String waktu;
  final String role;
  final String avatar;
  final String verifiedBadge;
  final int level;
  final int createdAtMs;
  final String replyToId;
  final String replyToName;
  final String replyToText;

  bool get hasReply => replyToText.isNotEmpty;

  factory ChatMessage.fromJson(Map<String, dynamic> json) {
    String pickName() {
      for (final key in const ['nama', 'username', 'displayName', 'author', 'sender']) {
        final val = json[key]?.toString().trim() ?? '';
        if (val.isNotEmpty) return val;
      }
      return 'Member';
    }

    final rawTime = (json['waktuLabel'] ?? json['waktu'] ?? '').toString().trim();
    final created = json['createdAt'];
    final createdMs = created is num ? created.toInt() : int.tryParse(created?.toString() ?? '') ?? 0;
    final timeLabel = rawTime.isNotEmpty ? rawTime : formatWibTime(createdMs);
    final av = AppConfig.resolveUrl(
      (json['avatar'] ?? json['foto'] ?? json['photoUrl'] ?? json['pp'] ?? '').toString(),
    );

    final replyObj = json['replyTo'];
    final rId = replyObj is Map
        ? (replyObj['id'] ?? '').toString()
        : (json['replyToId'] ?? '').toString();
    final rName = replyObj is Map
        ? (replyObj['nama'] ?? replyObj['username'] ?? '').toString()
        : (json['replyToName'] ?? '').toString();
    final rText = replyObj is Map
        ? (replyObj['teks'] ?? replyObj['text'] ?? '').toString()
        : (json['replyToText'] ?? '').toString();

    return ChatMessage(
      id: (json['id'] ?? '').toString(),
      username: pickName(),
      teks: (json['teks'] ?? json['text'] ?? json['message'] ?? '').toString(),
      waktu: timeLabel,
      role: (json['role'] ?? 'member').toString(),
      avatar: av,
      verifiedBadge: (json['verifiedBadge'] ?? json['verified_badge'] ?? 'none').toString(),
      level: json['level'] is num ? (json['level'] as num).toInt() : 1,
      createdAtMs: createdMs,
      replyToId: rId,
      replyToName: rName,
      replyToText: rText,
    );
  }
}

class AddonRequest {
  const AddonRequest({
    required this.id,
    required this.judul,
    required this.kategori,
    required this.deskripsi,
    required this.username,
    required this.votes,
  });

  final String id;
  final String judul;
  final String kategori;
  final String deskripsi;
  final String username;
  final int votes;

  factory AddonRequest.fromJson(Map<String, dynamic> json) {
    final upvotes = json['upvotes'];
    final voteCount = upvotes is List
        ? upvotes.length
        : (json['votes'] is num ? (json['votes'] as num).toInt() : 0);
    String pickName() {
      for (final key in const ['username', 'nama', 'displayName', 'author']) {
        final val = json[key]?.toString().trim() ?? '';
        if (val.isNotEmpty) return val;
      }
      return 'Member';
    }

    return AddonRequest(
      id: (json['id'] ?? '').toString(),
      judul: (json['judul'] ?? '').toString(),
      kategori: (json['kategori'] ?? 'Addon').toString(),
      deskripsi: (json['deskripsi'] ?? '').toString(),
      username: pickName(),
      votes: voteCount,
    );
  }
}

class ReleaseInfo {
  const ReleaseInfo({
    required this.version,
    required this.tagName,
    required this.notes,
    required this.apkUrl,
    required this.checksumUrl,
    required this.sizeBytes,
  });

  final String version;
  final String tagName;
  final String notes;
  final String apkUrl;
  final String? checksumUrl;
  final int sizeBytes;
}

class MaintenanceInfo {
  const MaintenanceInfo({
    this.enabled = false,
    this.active = false,
    this.scheduled = false,
    this.state = 'off',
    this.scope = 'web',
    this.title = 'Sedang Dalam Pemeliharaan',
    this.message = 'Sistem sedang diperbarui. Silakan coba lagi beberapa saat lagi.',
    this.startAt = 0,
    this.endAt = 0,
  });

  final bool enabled;
  final bool active;
  final bool scheduled;
  final String state; // 'off' | 'scheduled' | 'active' | 'ended'
  final String scope;
  final String title;
  final String message;
  final int startAt;
  final int endAt;

  /// Only blocks Android APK when maintenance is active AND scope is 'both'.
  bool get blocksAndroidApk => active && scope.trim().toLowerCase() == 'both';

  bool get hasEndTime => endAt > 0;
  bool get hasStartTime => startAt > 0;

  String formatRemaining(int nowMs) {
    final target = active ? endAt : (scheduled ? startAt : 0);
    if (target <= 0) return '';
    final diffSec = ((target - nowMs) / 1000).floor();
    if (diffSec <= 0) return '00:00:00';
    final days = diffSec ~/ 86400;
    final hours = (diffSec % 86400) ~/ 3600;
    final mins = (diffSec % 3600) ~/ 60;
    final secs = diffSec % 60;
    final hms =
        '${hours.toString().padLeft(2, '0')}:${mins.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}';
    return days > 0 ? '${days}h $hms' : hms;
  }

  factory MaintenanceInfo.fromJson(Map<String, dynamic> json) {
    final rawScope = (json['scope'] ?? 'web').toString().trim().toLowerCase();
    final isEnabled = json['enabled'] == true;
    final isActive = json['active'] == true;
    final isScheduled = json['scheduled'] == true;
    final rawState = (json['state'] ?? '').toString().trim().toLowerCase();
    final computedState = rawState.isNotEmpty
        ? rawState
        : (isActive
            ? 'active'
            : (isScheduled ? 'scheduled' : (isEnabled ? 'ended' : 'off')));
    return MaintenanceInfo(
      enabled: isEnabled,
      active: isActive,
      scheduled: isScheduled,
      state: computedState,
      scope: rawScope == 'both' ? 'both' : 'web',
      title: (json['title'] ?? 'Sedang Dalam Pemeliharaan').toString(),
      message: (json['message'] ?? 'Sistem sedang diperbarui. Silakan coba lagi beberapa saat lagi.').toString(),
      startAt: json['startAt'] is num ? (json['startAt'] as num).toInt() : 0,
      endAt: json['endAt'] is num ? (json['endAt'] as num).toInt() : 0,
    );
  }
}

class SitePopup {
  const SitePopup({
    required this.id,
    required this.title,
    required this.body,
    this.imageUrl = '',
    this.ctaLabel = '',
    this.ctaUrl = '',
    this.dismissMode = 'once',
    this.priority = 0,
    this.active = true,
  });

  final String id;
  final String title;
  final String body;
  final String imageUrl;
  final String ctaLabel;
  final String ctaUrl;
  final String dismissMode; // 'once' | 'daily' | 'session' | 'always'
  final int priority;
  final bool active;

  factory SitePopup.fromJson(Map<String, dynamic> json) {
    final rawMode = (json['dismissMode'] ?? 'once').toString().trim().toLowerCase();
    const validModes = {'once', 'daily', 'session', 'always'};
    return SitePopup(
      id: (json['id'] ?? '').toString(),
      title: (json['title'] ?? '').toString(),
      body: (json['body'] ?? '').toString(),
      imageUrl: (json['imageUrl'] ?? '').toString(),
      ctaLabel: (json['ctaLabel'] ?? '').toString(),
      ctaUrl: (json['ctaUrl'] ?? '').toString(),
      dismissMode: validModes.contains(rawMode) ? rawMode : 'once',
      priority: json['priority'] is num ? (json['priority'] as num).toInt() : 0,
      active: json['active'] == true,
    );
  }
}

class AuthProvidersInfo {
  const AuthProvidersInfo({
    this.google = false,
    this.github = false,
    this.discord = false,
    this.passkeyEnabled = true,
  });

  final bool google;
  final bool github;
  final bool discord;
  final bool passkeyEnabled;

  bool get hasAnyOAuth => google || github || discord;

  factory AuthProvidersInfo.fromJson(Map<String, dynamic> json) {
    return AuthProvidersInfo(
      google: json['google'] == true,
      github: json['github'] == true,
      discord: json['discord'] == true,
      passkeyEnabled: json['passkeyEnabled'] != false,
    );
  }
}

class LoginResult {
  const LoginResult({
    this.user,
    this.requires2fa = false,
    this.requiresNewDeviceOtp = false,
    this.hasPasskey = false,
    this.pendingToken = '',
    this.deviceHint = '',
  });

  final McidUser? user;
  final bool requires2fa;
  final bool requiresNewDeviceOtp;
  final bool hasPasskey;
  final String pendingToken;
  final String deviceHint;

  bool get needsChallenge => requires2fa || requiresNewDeviceOtp;
}

class LeaderboardEntry {
  const LeaderboardEntry({
    required this.username,
    required this.displayName,
    this.avatar = '',
    this.role = 'member',
    this.verifiedBadge = 'none',
    this.level = 1,
    this.exp = 0,
    this.downloads = 0,
    this.itemsCount = 0,
  });

  final String username;
  final String displayName;
  final String avatar;
  final String role;
  final String verifiedBadge;
  final int level;
  final int exp;
  final int downloads;
  final int itemsCount;

  factory LeaderboardEntry.fromJson(Map<String, dynamic> json) {
    return LeaderboardEntry(
      username: (json['username'] ?? '').toString(),
      displayName: (json['displayName'] ?? json['nama'] ?? json['username'] ?? 'Member').toString(),
      avatar: AppConfig.resolveUrl((json['avatar'] ?? json['foto'] ?? '').toString()),
      role: (json['role'] ?? 'member').toString(),
      verifiedBadge: (json['verifiedBadge'] ?? json['verified_badge'] ?? 'none').toString(),
      level: json['level'] is num ? (json['level'] as num).toInt() : 1,
      exp: json['exp'] is num ? (json['exp'] as num).toInt() : 0,
      downloads: json['downloads'] is num
          ? (json['downloads'] as num).toInt()
          : (json['totalDownloads'] is num ? (json['totalDownloads'] as num).toInt() : 0),
      itemsCount: json['itemsCount'] is num
          ? (json['itemsCount'] as num).toInt()
          : (json['totalItems'] is num ? (json['totalItems'] as num).toInt() : 0),
    );
  }
}
