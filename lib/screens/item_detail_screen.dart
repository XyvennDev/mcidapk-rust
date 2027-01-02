import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/config.dart';
import '../core/rust_bridge.dart';
import '../models/models.dart';
import '../state/providers.dart';
import '../widgets/smart_image.dart';
import '../widgets/user_badges.dart';

class ItemDetailScreen extends ConsumerStatefulWidget {
  const ItemDetailScreen({super.key, required this.item});
  final McidItem item;

  @override
  ConsumerState<ItemDetailScreen> createState() => _ItemDetailScreenState();
}

class _ItemDetailScreenState extends ConsumerState<ItemDetailScreen> {
  bool _loading = false;
  bool _bookmarked = false;
  List<Map<String, dynamic>> _reviews = const [];
  final Map<String, String> _replyDrafts = {};

  @override
  void deactivate() {
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    super.deactivate();
  }

  @override
  void initState() {
    super.initState();
    _loadExtras();
  }

  Future<void> _loadExtras() async {
    final api = ref.read(apiClientProvider);
    final results = await Future.wait<dynamic>([
      api.fetchReviews(widget.item.id),
      api.isBookmarked(widget.item.id),
    ]);
    if (!mounted) return;
    setState(() {
      _reviews = results[0] as List<Map<String, dynamic>>;
      _bookmarked = results[1] as bool;
    });
  }

  Future<void> _toggleBookmark() async {
    final target = !_bookmarked;
    setState(() => _bookmarked = target);
    try {
      await ref.read(apiClientProvider).setBookmark(widget.item.id, target);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(target ? 'Disimpan ke Bookmark.' : 'Dihapus dari Bookmark.')),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _bookmarked = !target);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(ref.read(apiClientProvider).extractError(e))),
      );
    }
  }

  Future<void> _download() async {
    setState(() => _loading = true);
    try {
      final url = await ref.read(apiClientProvider).requestDownloadUrl(widget.item.id, item: widget.item);
      if (url == null) throw Exception('Link download tidak tersedia.');
      final safeUrl = RustCore.instance.validateUrl(AppConfig.resolveUrl(url));
      if (safeUrl == null) {
        throw Exception('URL download ditolak oleh validator keamanan Rust.');
      }
      if (AppConfig.isDirectDownloadUrl(safeUrl)) {
        try {
          const ch = MethodChannel('id.web.mcid.hub/updater');
          await ch.invokeMethod<String>('enqueueDirectDownload', {
            'url': safeUrl,
            'title': widget.item.judul,
          });
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Unduhan dimulai di notifikasi HP (folder Download).'),
            ),
          );
          return;
        } catch (_) {
          // Fallback to external browser if DownloadManager is unavailable.
        }
      }
      final launched = await launchUrl(
        Uri.parse(safeUrl),
        mode: LaunchMode.externalApplication,
      );
      if (!launched) throw Exception('Tidak dapat membuka browser.');
    } catch (e) {
      if (!mounted) return;
      final msg = ref.read(apiClientProvider).extractError(e);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _openReviewModal() async {
    int stars = 5;
    final commentCtrl = TextEditingController();
    final sent = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            20,
            20,
            MediaQuery.of(ctx).viewInsets.bottom + 24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Beri Rating & Ulasan',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(
                  5,
                  (i) => IconButton(
                    onPressed: () => setModalState(() => stars = i + 1),
                    icon: Icon(
                      i < stars ? Icons.star_rounded : Icons.star_outline_rounded,
                      size: 34,
                      color: const Color(0xFFF59E0B),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: commentCtrl,
                maxLines: 3,
                decoration: const InputDecoration(hintText: 'Tulis pengalamanmu...'),
              ),
              const SizedBox(height: 16),
              FilledButton(
                style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(50)),
                onPressed: () async {
                  try {
                    await ref.read(apiClientProvider).submitReview(
                          widget.item.id,
                          stars,
                          commentCtrl.text,
                        );
                    if (ctx.mounted) Navigator.of(ctx).pop(true);
                  } catch (e) {
                    if (!ctx.mounted) return;
                    ScaffoldMessenger.of(ctx).showSnackBar(
                      SnackBar(content: Text(ref.read(apiClientProvider).extractError(e))),
                    );
                  }
                },
                child: const Text('Kirim Ulasan'),
              ),
            ],
          ),
        ),
      ),
    );
    commentCtrl.dispose();
    if (sent == true) _loadExtras();
  }

  Future<void> _openReportModal() async {
    final reasonCtrl = TextEditingController();
    final sent = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          20,
          20,
          MediaQuery.of(ctx).viewInsets.bottom + 24,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Laporkan Link Bermasalah',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
            const SizedBox(height: 12),
            TextField(
              controller: reasonCtrl,
              maxLines: 3,
              decoration: const InputDecoration(hintText: 'Misal: link rusak / file hilang'),
            ),
            const SizedBox(height: 16),
            FilledButton(
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(50)),
              onPressed: () async {
                try {
                  await ref.read(apiClientProvider).reportLink(widget.item.id, reasonCtrl.text);
                  if (ctx.mounted) Navigator.of(ctx).pop(true);
                } catch (e) {
                  if (!ctx.mounted) return;
                  ScaffoldMessenger.of(ctx).showSnackBar(
                    SnackBar(content: Text(ref.read(apiClientProvider).extractError(e))),
                  );
                }
              },
              child: const Text('Kirim Laporan'),
            ),
          ],
        ),
      ),
    );
    reasonCtrl.dispose();
    if (sent == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Laporan dikirim ke admin. Terima kasih!')),
      );
    }
  }


  Future<void> _openReplyModal(String reviewUserId, String reviewerName) async {
    final ctrl = TextEditingController(text: _replyDrafts[reviewUserId] ?? '');
    final sent = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          20,
          20,
          MediaQuery.of(ctx).viewInsets.bottom + 24,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Balas Ulasan @$reviewerName',
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: ctrl,
              maxLines: 3,
              onChanged: (v) => _replyDrafts[reviewUserId] = v,
              decoration: const InputDecoration(hintText: 'Tulis balasan...'),
            ),
            const SizedBox(height: 16),
            FilledButton(
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
              onPressed: () async {
                try {
                  await ref.read(apiClientProvider).replyReview(
                        widget.item.id,
                        reviewUserId,
                        ctrl.text,
                      );
                  _replyDrafts.remove(reviewUserId);
                  if (ctx.mounted) Navigator.of(ctx).pop(true);
                } catch (e) {
                  if (!ctx.mounted) return;
                  ScaffoldMessenger.of(ctx).showSnackBar(
                    SnackBar(content: Text(ref.read(apiClientProvider).extractError(e))),
                  );
                }
              },
              child: const Text('Kirim Balasan'),
            ),
          ],
        ),
      ),
    );
    ctrl.dispose();
    if (sent == true) _loadExtras();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final it = widget.item;

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 268,
            pinned: true,
            actions: [
              IconButton.filledTonal(
                onPressed: _toggleBookmark,
                icon: Icon(
                  _bookmarked ? Icons.bookmark_rounded : Icons.bookmark_outline_rounded,
                  color: _bookmarked ? cs.primary : null,
                ),
              ),
              const SizedBox(width: 6),
              IconButton.filledTonal(
                onPressed: () {
                  SharePlus.instance.share(
                    ShareParams(
                      text: '${it.judul} — ${AppConfig.apiBaseUrl}/addon/${it.id}',
                    ),
                  );
                },
                icon: const Icon(Icons.share_rounded),
              ),
              const SizedBox(width: 8),
            ],
            flexibleSpace: FlexibleSpaceBar(
              background: Stack(
                fit: StackFit.expand,
                children: [
                  ColoredBox(color: cs.surfaceContainerHighest),
                  Opacity(
                    opacity: 0.25,
                    child: SmartImage(url: it.gambar, category: it.kategori, fit: BoxFit.cover),
                  ),
                  SafeArea(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(32, 40, 32, 24),
                      child: Center(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(20),
                          child: SmartImage(
                            url: it.gambar,
                            category: it.kategori,
                            fit: BoxFit.contain,
                          ),
                        ),
                      ),
                    ),
                  ),
                  Positioned.fill(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.black.withValues(alpha: 0.25),
                            Colors.transparent,
                            cs.surface,
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 118),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      Chip(label: Text(it.kategori)),
                      if (it.safeVerified)
                        Chip(
                          avatar: Icon(Icons.verified_rounded, size: 16, color: cs.primary),
                          label: const Text('Aman'),
                        ),
                      if (it.featured)
                        const Chip(
                          avatar: Icon(Icons.auto_awesome_rounded, size: 16),
                          label: Text('Unggulan'),
                        ),
                      if (AppConfig.isDirectDownloadUrl(it.link))
                        const Chip(
                          avatar: Icon(Icons.download_for_offline_rounded, size: 16, color: Color(0xFF0284C7)),
                          label: Text('Direct Download'),
                        ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    it.judul,
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w900,
                        ),
                  ),
                  const SizedBox(height: 14),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 10),
                      child: Row(
                        children: [
                          _statCol(
                            Icons.star_rounded,
                            const Color(0xFFF59E0B),
                            it.ratingCount > 0 ? it.ratingAvg.toStringAsFixed(1) : '-',
                            '${it.ratingCount} rating',
                          ),
                          _statCol(
                            Icons.download_rounded,
                            cs.primary,
                            '${it.downloads}',
                            'Download',
                          ),
                          _statCol(
                            Icons.storage_rounded,
                            cs.primary,
                            it.ukuran.isEmpty ? '-' : it.ukuran,
                            'Ukuran',
                          ),
                          _statCol(
                            Icons.tag_rounded,
                            cs.primary,
                            it.versi.isEmpty ? '-' : 'v${it.versi}',
                            'Versi',
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Card(
                    child: ListTile(
                      leading: it.authorAvatar.isNotEmpty
                          ? ClipOval(
                              child: SizedBox(
                                width: 42,
                                height: 42,
                                child: SmartImage(url: it.authorAvatar, fit: BoxFit.cover),
                              ),
                            )
                          : CircleAvatar(
                              backgroundColor: cs.primaryContainer,
                              child: Text(
                                it.authorName.isNotEmpty ? it.authorName[0].toUpperCase() : 'M',
                                style: TextStyle(fontWeight: FontWeight.w900, color: cs.onPrimaryContainer),
                              ),
                            ),
                      title: Wrap(
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 5,
                        runSpacing: 4,
                        children: [
                          Text(it.authorName, style: const TextStyle(fontWeight: FontWeight.w800)),
                          VerifiedCheck(badge: it.authorVerifiedBadge, size: 15),
                          RolePill(role: it.authorRole),
                        ],
                      ),
                      subtitle: Text(
                        AppConfig.isMemberRole(it.authorRole)
                            ? 'Dari member @${it.authorName}'
                            : 'Oleh @${it.authorName}',
                      ),
                      trailing: TextButton.icon(
                        onPressed: _openReportModal,
                        icon: const Icon(Icons.flag_outlined, size: 16),
                        label: const Text('Lapor'),
                      ),
                    ),
                  ),
                  if (it.screenshots.isNotEmpty) ...[
                    const SizedBox(height: 20),
                    const Text('Galeri', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900)),
                    const SizedBox(height: 10),
                    SizedBox(
                      height: 140,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: it.screenshots.length,
                        separatorBuilder: (_, _) => const SizedBox(width: 10),
                        itemBuilder: (_, i) => ClipRRect(
                          borderRadius: BorderRadius.circular(18),
                          child: SizedBox(
                            width: 220,
                            child: SmartImage(url: it.screenshots[i], category: it.kategori),
                          ),
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 20),
                  const Text('Deskripsi', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900)),
                  const SizedBox(height: 8),
                  Text(
                    it.desk.isEmpty ? 'Tidak ada deskripsi tambahan.' : it.desk,
                    style: const TextStyle(height: 1.6),
                  ),
                  if (it.changelog.isNotEmpty) ...[
                    const SizedBox(height: 20),
                    const Text('Changelog', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900)),
                    const SizedBox(height: 8),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Text(it.changelog, style: const TextStyle(height: 1.5)),
                      ),
                    ),
                  ],
                  if (it.compat.isNotEmpty || it.tags.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        ...it.compat.map((c) => Chip(label: Text('MC $c'))),
                        ...it.tags.map((t) => Chip(label: Text('#$t'))),
                      ],
                    ),
                  ],
                  const SizedBox(height: 24),
                  Row(
                    children: [
                      Text(
                        'Ulasan (${_reviews.length})',
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900),
                      ),
                      const Spacer(),
                      FilledButton.tonalIcon(
                        onPressed: _openReviewModal,
                        icon: const Icon(Icons.rate_review_rounded, size: 16),
                        label: const Text('Tulis Ulasan'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  if (_reviews.isEmpty)
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Text(
                          'Belum ada ulasan. Jadilah yang pertama memberi rating!',
                          style: TextStyle(color: cs.onSurfaceVariant),
                        ),
                      ),
                    )
                  else
                    ..._reviews.take(15).map((rev) {
                      final name = (rev['username'] ?? rev['nama'] ?? 'Member').toString();
                      final body = (rev['komentar'] ?? rev['text'] ?? rev['comment'] ?? rev['pesan'] ?? rev['ulasan'] ?? '').toString().trim();
                      final revDate = formatWibDate(rev['updatedAt'] ?? rev['createdAt']);
                      final stars = (rev['rating'] is num) ? (rev['rating'] as num).toInt() : 5;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Card(
                          child: Padding(
                            padding: const EdgeInsets.all(14),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Text(name, style: const TextStyle(fontWeight: FontWeight.w800)),
                                    const Spacer(),
                                    const Icon(Icons.star_rounded, size: 15, color: Color(0xFFF59E0B)),
                                    const SizedBox(width: 2),
                                    Text('$stars', style: const TextStyle(fontWeight: FontWeight.w700)),
                                  ],
                                ),
                                if (revDate.isNotEmpty) ...[
                                  const SizedBox(height: 2),
                                  Text(
                                    revDate,
                                    style: TextStyle(fontSize: 11, color: cs.onSurfaceVariant),
                                  ),
                                ],
                                if (body.isNotEmpty) ...[
                                  const SizedBox(height: 6),
                                  Text(body, style: const TextStyle(height: 1.35)),
                                ],
                                if ((rev['reply'] ?? rev['balasan'] ?? '').toString().trim().isNotEmpty) ...[
                                  const SizedBox(height: 8),
                                  Container(
                                    width: double.infinity,
                                    padding: const EdgeInsets.all(10),
                                    decoration: BoxDecoration(
                                      color: cs.primaryContainer.withValues(alpha: 0.45),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Text(
                                      'Balasan: ${(rev['reply'] ?? rev['balasan']).toString().trim()}',
                                      style: const TextStyle(fontSize: 12.5, height: 1.35),
                                    ),
                                  ),
                                ],
                                if ((rev['userId'] ?? rev['id'] ?? '').toString().trim().isNotEmpty)
                                  Align(
                                    alignment: Alignment.centerRight,
                                    child: TextButton.icon(
                                      onPressed: () => _openReplyModal(
                                        (rev['userId'] ?? rev['id']).toString().trim(),
                                        name,
                                      ),
                                      icon: const Icon(Icons.reply_rounded, size: 15),
                                      label: const Text('Balas', style: TextStyle(fontSize: 12)),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      );
                    }),
                ],
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
          child: FilledButton.icon(
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(54),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
            ),
            onPressed: _loading ? null : _download,
            icon: _loading
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.download_rounded),
            label: Text(_loading ? 'Menyiapkan link...' : 'Download Sekarang'),
          ),
        ),
      ),
    );
  }

  Widget _statCol(IconData icon, Color color, String value, String label) {
    return Expanded(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 3),
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(height: 4),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13)),
          Text(label, style: const TextStyle(fontSize: 10, color: Colors.grey)),
        ],
      )),
    );
  }
}
