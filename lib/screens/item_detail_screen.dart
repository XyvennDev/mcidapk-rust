import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/config.dart';
import '../core/rust_bridge.dart';
import '../models/models.dart';
import '../state/providers.dart';
import '../widgets/smart_image.dart';

class ItemDetailScreen extends ConsumerStatefulWidget {
  const ItemDetailScreen({super.key, required this.item});
  final McidItem item;

  @override
  ConsumerState<ItemDetailScreen> createState() => _ItemDetailScreenState();
}

class _ItemDetailScreenState extends ConsumerState<ItemDetailScreen> {
  bool _loading = false;
  List<Map<String, dynamic>> _reviews = const [];

  @override
  void initState() {
    super.initState();
    _loadReviews();
  }

  Future<void> _loadReviews() async {
    final revs = await ref.read(apiClientProvider).fetchReviews(widget.item.id);
    if (mounted) setState(() => _reviews = revs);
  }

  Future<void> _download() async {
    setState(() => _loading = true);
    try {
      final url = await ref.read(apiClientProvider).requestDownloadUrl(widget.item.id);
      if (url == null) throw Exception('Link download tidak tersedia.');
      final safeUrl = RustCore.instance.validateUrl(url);
      if (safeUrl == null) {
        throw Exception('URL download ditolak oleh validator keamanan Rust.');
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

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final it = widget.item;

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 260,
            pinned: true,
            actions: [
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
                  SmartImage(url: it.gambar, category: it.kategori),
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
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 110),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      Chip(label: Text(it.kategori)),
                      if (it.versi.isNotEmpty) Chip(label: Text('v${it.versi}')),
                      if (it.ukuran.isNotEmpty) Chip(label: Text(it.ukuran)),
                      if (it.safeVerified)
                        Chip(
                          avatar: Icon(Icons.verified_rounded, size: 16, color: cs.primary),
                          label: const Text('Aman'),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    it.judul,
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w900,
                        ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Oleh ${it.authorName} • ${it.downloads} download',
                    style: TextStyle(color: cs.onSurfaceVariant),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    'Deskripsi',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    it.desk.isEmpty ? 'Tidak ada deskripsi tambahan.' : it.desk,
                    style: const TextStyle(height: 1.55),
                  ),
                  if (_reviews.isNotEmpty) ...[
                    const SizedBox(height: 24),
                    Text(
                      'Ulasan (${_reviews.length})',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                    ),
                    const SizedBox(height: 10),
                    ..._reviews.take(10).map((rev) {
                      final name = (rev['username'] ?? rev['nama'] ?? 'Member').toString();
                      final body = (rev['komentar'] ?? rev['text'] ?? '').toString();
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
                                    Text('$stars', style: const TextStyle(fontWeight: FontWeight.w700)),
                                  ],
                                ),
                                if (body.isNotEmpty) ...[
                                  const SizedBox(height: 6),
                                  Text(body),
                                ],
                              ],
                            ),
                          ),
                        ),
                      );
                    }),
                  ],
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
}
