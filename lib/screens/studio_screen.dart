import '../widgets/ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../core/config.dart';
import '../core/rust_bridge.dart';
import '../models/models.dart';
import '../state/providers.dart';
import '../widgets/modern_icons.dart';
import '../widgets/skeletons.dart';
import '../widgets/smart_image.dart';
import 'item_detail_screen.dart';

class StudioScreen extends ConsumerStatefulWidget {
  const StudioScreen({super.key});

  @override
  ConsumerState<StudioScreen> createState() => _StudioScreenState();
}

class _StudioScreenState extends ConsumerState<StudioScreen> {
  bool _loading = true;
  List<McidItem> _items = const [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final api = ref.read(apiClientProvider);
      final me = ref.read(currentUserProvider).value;
      final all = await api.fetchStudioItems();
      if (!mounted) return;
      final allowedRole = me != null &&
          const {'creator', 'admin', 'coadmin', 'moderator'}
              .contains(me.role.trim().toLowerCase());
      if (!allowedRole) {
        setState(() => _items = const []);
      } else {
        final myUser = me.username.trim().toLowerCase();
        setState(() {
          _items = all.where((it) {
            final aUser = (it.raw['authorUsername'] ?? it.raw['author'] ?? '')
                .toString()
                .trim()
                .toLowerCase();
            return myUser.isNotEmpty && aUser == myUser;
          }).toList();
        });
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(ref.read(apiClientProvider).extractError(e))),
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _openEditor({McidItem? existing}) async {
    final titleCtrl = TextEditingController(text: existing?.judul ?? '');
    final verCtrl = TextEditingController(text: existing?.versi ?? '1.0.0');
    final sizeCtrl = TextEditingController(text: existing?.ukuran ?? '');
    final linkCtrl = TextEditingController(text: existing?.link ?? '');
    final imgCtrl = TextEditingController(text: existing?.gambar ?? '');
    final deskCtrl = TextEditingController(text: existing?.desk ?? '');
    final logCtrl = TextEditingController(text: existing?.changelog ?? '');
    String kategori = existing?.kategori ?? 'Addon';
    String status = (existing?.raw['status'] ?? 'published').toString();
    bool saving = false;

    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            16,
            20,
            MediaQuery.of(ctx).viewInsets.bottom + 24,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  existing == null ? 'Tambah Resource Baru' : 'Edit Resource',
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 14),
                if (imgCtrl.text.trim().isNotEmpty) ...[
                  ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: SizedBox(
                      height: 110,
                      child: SmartImage(
                        url: imgCtrl.text.trim(),
                        category: kategori,
                        fit: BoxFit.contain,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                ],
                TextField(
                  controller: titleCtrl,
                  decoration: const InputDecoration(labelText: 'Judul Resource'),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: AppConfig.categories
                      .where((c) => c != 'Semua')
                      .map((c) => ChoiceChip(
                            label: Text(c),
                            selected: kategori == c,
                            onSelected: (_) => setModalState(() => kategori = c),
                          ))
                      .toList(),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: verCtrl,
                        decoration: const InputDecoration(labelText: 'Versi'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: sizeCtrl,
                        decoration: const InputDecoration(labelText: 'Ukuran (mis. 4.2 MB)'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: linkCtrl,
                  keyboardType: TextInputType.url,
                  decoration: const InputDecoration(labelText: 'Link Download (https://...)'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: imgCtrl,
                  keyboardType: TextInputType.url,
                  onChanged: (_) => setModalState(() {}),
                  decoration: const InputDecoration(labelText: 'URL Gambar / Icon Cover'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: deskCtrl,
                  maxLines: 3,
                  decoration: const InputDecoration(labelText: 'Deskripsi'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: logCtrl,
                  maxLines: 2,
                  decoration: const InputDecoration(labelText: 'Changelog (opsional)'),
                ),
                const SizedBox(height: 12),
                SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(value: 'published', label: Text('Publik')),
                    ButtonSegment(value: 'draft', label: Text('Draft')),
                  ],
                  selected: {status == 'draft' ? 'draft' : 'published'},
                  onSelectionChanged: (s) => setModalState(() => status = s.first),
                ),
                const SizedBox(height: 16),
                FilledButton(
                  style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(50)),
                  onPressed: saving
                      ? null
                      : () async {
                          final rawLink = linkCtrl.text.trim();
                          final rawImg = imgCtrl.text.trim();
                          if (titleCtrl.text.trim().isEmpty || rawLink.isEmpty) {
                            ScaffoldMessenger.of(ctx).showSnackBar(
                              const SnackBar(
                                content: Text('Judul dan Link Download wajib diisi.'),
                              ),
                            );
                            return;
                          }
                          final resolvedLink = AppConfig.resolveUrl(rawLink);
                          if (RustCore.instance.validateUrl(resolvedLink) == null) {
                            ScaffoldMessenger.of(ctx).showSnackBar(
                              const SnackBar(
                                content: Text('Link Download harus memakai HTTPS yang valid.'),
                              ),
                            );
                            return;
                          }
                          if (rawImg.isNotEmpty &&
                              !(rawImg.toLowerCase().startsWith('data:image/') && !rawImg.toLowerCase().startsWith('data:image/svg')) &&
                              RustCore.instance.validateUrl(AppConfig.resolveUrl(rawImg)) == null) {
                            ScaffoldMessenger.of(ctx).showSnackBar(
                              const SnackBar(
                                content: Text('URL Gambar Cover harus memakai HTTPS yang valid.'),
                              ),
                            );
                            return;
                          }
                          setModalState(() => saving = true);
                          try {
                            final api = ref.read(apiClientProvider);
                            final payload = {
                              'judul': titleCtrl.text.trim(),
                              'kategori': kategori,
                              'versi': verCtrl.text.trim(),
                              'ukuran': sizeCtrl.text.trim(),
                              'link': resolvedLink,
                              'gambar': imgCtrl.text.trim(),
                              'desk': deskCtrl.text.trim(),
                              'changelog': logCtrl.text.trim(),
                              'status': status,
                              if (existing != null) 'screenshots': existing.screenshots,
                              if (existing != null) 'tags': existing.tags,
                              if (existing != null) 'compat': existing.compat,
                              if (existing != null) 'storageProvider': existing.storageProvider,
                              if (existing != null) 'storageKey': existing.storageKey,
                              if (existing != null) 'coverStorageProvider': existing.coverStorageProvider,
                              if (existing != null) 'coverStorageKey': existing.coverStorageKey,
                            };
                            if (existing == null) {
                              await api.createItem(payload);
                            } else {
                              await api.updateItem(existing.id, payload);
                            }
                            if (ctx.mounted) Navigator.of(ctx).pop(true);
                          } catch (e) {
                            if (!ctx.mounted) return;
                            setModalState(() => saving = false);
                            ScaffoldMessenger.of(ctx).showSnackBar(
                              SnackBar(
                                content: Text(ref.read(apiClientProvider).extractError(e)),
                              ),
                            );
                          }
                        },
                  child: saving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(existing == null ? 'Publikasikan' : 'Simpan Perubahan'),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    for (final c in [titleCtrl, verCtrl, sizeCtrl, linkCtrl, imgCtrl, deskCtrl, logCtrl]) {
      c.dispose();
    }
    if (saved == true) {
      ref.invalidate(itemsProvider);
      await _load();
    }
  }

  Future<void> _deleteItem(McidItem item) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Resource?'),
        content: Text('Yakin ingin menghapus "${item.judul}" secara permanen?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirm != true) return;
    try {
      await ref.read(apiClientProvider).deleteItem(item.id);
      ref.invalidate(itemsProvider);
      await _load();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(ref.read(apiClientProvider).extractError(e))),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final me = ref.watch(currentUserProvider).value;
    final canAccess = me != null &&
        const {'creator', 'admin', 'coadmin', 'moderator'}
            .contains(me.role.trim().toLowerCase());
    if (!canAccess) {
      return Scaffold(
        appBar: HeroBar(title: const Text('Studio Kreator')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.lock_outline_rounded, size: 52, color: cs.onSurfaceVariant),
                const SizedBox(height: 14),
                const Text(
                  'Akses Khusus Kreator',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 6),
                Text(
                  'Akun kamu belum memiliki role Kreator. Hubungi admin di Mcid Hub untuk mengajukan akses upload.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 13.5, color: cs.onSurfaceVariant),
                ),
              ],
            ),
          ),
        ),
      );
    }
    final totalDownloads = _items.fold<int>(0, (acc, it) => acc + it.downloads);
    final rated = _items.where((it) => it.ratingCount > 0).toList();
    final avgRating = rated.isEmpty
        ? 0.0
        : rated.fold<double>(0, (acc, it) => acc + it.ratingAvg) / rated.length;

    return Scaffold(
      appBar: HeroBar(
        title: const Text('Studio Kreator'),
        actions: [
          IconButton(
            tooltip: 'Muat ulang',
            onPressed: _load,
            icon: const Icon(Icons.refresh_rounded),
          ),
          const SizedBox(width: 4),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openEditor(),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Tambah'),
      ),
      body: _loading
          ? const ListSkeleton(count: 5, height: 84)
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 100),
                children: [
                  Row(
                    children: [
                      _StatCard(label: 'Resource', value: '${_items.length}', icon: ModernIconName.studio),
                      const SizedBox(width: 10),
                      _StatCard(label: 'Download', value: '$totalDownloads', icon: ModernIconName.download),
                      const SizedBox(width: 10),
                      _StatCard(
                        label: 'Rating',
                        value: avgRating > 0 ? avgRating.toStringAsFixed(1) : '-',
                        icon: ModernIconName.star,
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  if (_items.isEmpty)
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          children: [
                            ModernIcon(ModernIconName.studio, size: 42, color: cs.onSurfaceVariant),
                            const SizedBox(height: 10),
                            const Text(
                              'Belum Ada Resource',
                              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Tekan tombol + Tambah untuk mulai mengunggah karya pertamamu.',
                              textAlign: TextAlign.center,
                              style: TextStyle(fontSize: 13, color: cs.onSurfaceVariant),
                            ),
                          ],
                        ),
                      ),
                    )
                  else
                    ..._items.map((it) {
                      final isDraft = (it.raw['status'] ?? '').toString() == 'draft';
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Card(
                          child: ListTile(
                            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            leading: ClipRRect(
                              borderRadius: BorderRadius.circular(12),
                              child: SizedBox(
                                width: 52,
                                height: 52,
                                child: SmartImage(url: it.gambar, category: it.kategori),
                              ),
                            ),
                            title: Text(
                              it.judul,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontWeight: FontWeight.w800),
                            ),
                            subtitle: Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                                  decoration: BoxDecoration(
                                    color: (isDraft ? Colors.amber : cs.primary)
                                        .withValues(alpha: 0.16),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    isDraft ? 'DRAFT' : 'PUBLIK',
                                    style: TextStyle(
                                      fontSize: 9.5,
                                      fontWeight: FontWeight.w900,
                                      color: isDraft ? Colors.amber : cs.primary,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Text('${it.downloads} unduhan', style: const TextStyle(fontSize: 12)),
                              ],
                            ),
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => ItemDetailScreen(item: it),
                              ),
                            ),
                            trailing: PopupMenuButton<String>(
                              onSelected: (v) {
                                if (v == 'edit') _openEditor(existing: it);
                                if (v == 'delete') _deleteItem(it);
                              },
                              itemBuilder: (_) => const [
                                PopupMenuItem(value: 'edit', child: Text('Edit')),
                                PopupMenuItem(value: 'delete', child: Text('Hapus')),
                              ],
                            ),
                          ),
                        ),
                      );
                    }),
                ],
              ),
            ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({required this.label, required this.value, required this.icon});
  final String label;
  final String value;
  final ModernIconName icon;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
        decoration: BoxDecoration(
          color: cs.surfaceContainerHigh,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: cs.outlineVariant.withValues(alpha: 0.25)),
        ),
        child: Column(
          children: [
            ModernIcon(icon, size: 18, color: cs.primary, active: true),
            const SizedBox(height: 6),
            Text(value, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900)),
            Text(label, style: TextStyle(fontSize: 11, color: cs.onSurfaceVariant)),
          ],
        ),
      ),
    );
  }
}
