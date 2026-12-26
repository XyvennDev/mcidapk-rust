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
    required this.tags,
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
  final List<String> tags;
  final Map<String, dynamic> raw;

  factory McidItem.fromJson(Map<String, dynamic> json) {
    List<String> toStrList(dynamic v) =>
        v is List ? v.map((e) => e.toString()).where((e) => e.trim().isNotEmpty).toList() : const [];

    return McidItem(
      id: (json['id'] ?? '').toString(),
      judul: (json['judul'] ?? 'Tanpa Judul').toString(),
      kategori: (json['kategori'] ?? 'Addon').toString(),
      desk: (json['desk'] ?? '').toString(),
      gambar: (json['gambar'] ?? '').toString(),
      versi: (json['versi'] ?? '').toString(),
      ukuran: (json['ukuran'] ?? '').toString(),
      changelog: (json['changelog'] ?? '').toString(),
      compat: toStrList(json['compat']),
      screenshots: toStrList(json['screenshots']),
      downloads: (json['downloads'] is num) ? (json['downloads'] as num).toInt() : 0,
      ratingAvg: (json['ratingAvg'] is num) ? (json['ratingAvg'] as num).toDouble() : 0.0,
      ratingCount: (json['ratingCount'] is num) ? (json['ratingCount'] as num).toInt() : 0,
      featured: json['featured'] == true,
      safeVerified: json['safeVerified'] == true,
      authorName: (json['author'] ?? json['authorUsername'] ?? 'Mcid Hub').toString(),
      tags: toStrList(json['tags']),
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
  });

  final String id;
  final String username;
  final String displayName;
  final String role;

  factory McidUser.fromJson(Map<String, dynamic> json) => McidUser(
        id: (json['id'] ?? '').toString(),
        username: (json['username'] ?? '').toString(),
        displayName: (json['nama'] ?? json['displayName'] ?? json['username'] ?? '').toString(),
        role: (json['role'] ?? 'member').toString(),
      );
}

class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.username,
    required this.teks,
    required this.waktu,
    required this.role,
  });

  final String id;
  final String username;
  final String teks;
  final String waktu;
  final String role;

  factory ChatMessage.fromJson(Map<String, dynamic> json) => ChatMessage(
        id: (json['id'] ?? '').toString(),
        username: (json['username'] ?? 'Member').toString(),
        teks: (json['teks'] ?? '').toString(),
        waktu: (json['waktuLabel'] ?? json['waktu'] ?? '').toString(),
        role: (json['role'] ?? 'member').toString(),
      );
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
    return AddonRequest(
      id: (json['id'] ?? '').toString(),
      judul: (json['judul'] ?? '').toString(),
      kategori: (json['kategori'] ?? 'Addon').toString(),
      deskripsi: (json['deskripsi'] ?? '').toString(),
      username: (json['username'] ?? 'Member').toString(),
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
