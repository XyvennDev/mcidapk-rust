import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../core/config.dart';
import '../state/providers.dart';
import '../widgets/skeletons.dart';

class CommunityScreen extends ConsumerStatefulWidget {
  const CommunityScreen({super.key});

  @override
  ConsumerState<CommunityScreen> createState() => _CommunityScreenState();
}

class _CommunityScreenState extends ConsumerState<CommunityScreen> {
  int _tab = 0;
  final _msgCtrl = TextEditingController();
  bool _sending = false;

  @override
  void dispose() {
    _msgCtrl.dispose();
    super.dispose();
  }

  Color _roleColor(String role, ColorScheme cs) {
    switch (role.toLowerCase()) {
      case 'admin':
        return const Color(0xFFEF4444);
      case 'coadmin':
        return const Color(0xFFF59E0B);
      case 'moderator':
        return const Color(0xFF3B82F6);
      case 'creator':
        return const Color(0xFF10B981);
      default:
        return cs.primary;
    }
  }

  Future<void> _send() async {
    final text = _msgCtrl.text.trim();
    if (text.isEmpty) return;
    setState(() => _sending = true);
    try {
      await ref.read(apiClientProvider).sendMessage(text);
      _msgCtrl.clear();
      ref.invalidate(chatMessagesProvider);
    } catch (e) {
      if (!mounted) return;
      final msg = ref.read(apiClientProvider).extractError(e);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _openRequestSheet() async {
    final titleCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    String category = 'Addon';

    final created = await showModalBottomSheet<bool>(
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
              const Text(
                'Buat Request Baru',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: titleCtrl,
                decoration: const InputDecoration(hintText: 'Judul addon / map / texture'),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                children: AppConfig.categories
                    .where((c) => c != 'Semua')
                    .map(
                      (c) => ChoiceChip(
                        label: Text(c),
                        selected: category == c,
                        onSelected: (_) => setModalState(() => category = c),
                      ),
                    )
                    .toList(),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: descCtrl,
                maxLines: 3,
                decoration: const InputDecoration(hintText: 'Deskripsi singkat (opsional)'),
              ),
              const SizedBox(height: 16),
              FilledButton(
                style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(50)),
                onPressed: () async {
                  if (titleCtrl.text.trim().isEmpty) return;
                  try {
                    await ref.read(apiClientProvider).createRequest(
                          titleCtrl.text,
                          category,
                          descCtrl.text,
                        );
                    if (ctx.mounted) Navigator.of(ctx).pop(true);
                  } catch (e) {
                    if (!ctx.mounted) return;
                    ScaffoldMessenger.of(ctx).showSnackBar(
                      SnackBar(content: Text(ref.read(apiClientProvider).extractError(e))),
                    );
                  }
                },
                child: const Text('Kirim Request'),
              ),
            ],
          ),
        ),
      ),
    );
    titleCtrl.dispose();
    descCtrl.dispose();
    if (created == true) ref.invalidate(requestsProvider);
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final userAsync = ref.watch(currentUserProvider);
    final me = userAsync.value;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Komunitas'),
        actions: [
          if (_tab == 1)
            IconButton.filledTonal(
              onPressed: _openRequestSheet,
              icon: const Icon(Icons.add_rounded),
            ),
          const SizedBox(width: 8),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: SegmentedButton<int>(
              segments: const [
                ButtonSegment(value: 0, label: Text('Obrolan'), icon: Icon(Icons.forum_rounded)),
                ButtonSegment(value: 1, label: Text('Request'), icon: Icon(Icons.lightbulb_rounded)),
              ],
              selected: {_tab},
              onSelectionChanged: (s) => setState(() => _tab = s.first),
            ),
          ),
          Expanded(
            child: _tab == 0
                ? ref.watch(chatMessagesProvider).when(
                      loading: () => const ListSkeleton(count: 6, height: 76),
                      error: (e, _) => Center(child: Text(ref.read(apiClientProvider).extractError(e))),
                      data: (msgs) => RefreshIndicator(
                        onRefresh: () async => ref.invalidate(chatMessagesProvider),
                        child: ListView.builder(
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 18),
                          itemCount: msgs.length,
                          itemBuilder: (_, i) {
                            final m = msgs[i];
                            final isMe = me != null && m.username.toLowerCase() == me.username.toLowerCase();
                            final roleCol = _roleColor(m.role, cs);
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: Row(
                                mainAxisAlignment: isMe ? MainAxisAlignment.end : MainAxisAlignment.start,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  if (!isMe) ...[
                                    CircleAvatar(
                                      radius: 17,
                                      backgroundColor: roleCol.withValues(alpha: 0.2),
                                      child: Text(
                                        m.username.isNotEmpty ? m.username[0].toUpperCase() : 'M',
                                        style: TextStyle(
                                          color: roleCol,
                                          fontWeight: FontWeight.w900,
                                          fontSize: 13,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                  ],
                                  Flexible(
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                                      decoration: BoxDecoration(
                                        color: isMe
                                            ? cs.primaryContainer
                                            : Theme.of(context).cardTheme.color,
                                        borderRadius: BorderRadius.only(
                                          topLeft: const Radius.circular(18),
                                          topRight: const Radius.circular(18),
                                          bottomLeft: Radius.circular(isMe ? 18 : 4),
                                          bottomRight: Radius.circular(isMe ? 4 : 18),
                                        ),
                                        border: Border.all(
                                          color: isMe
                                              ? cs.primary.withValues(alpha: 0.35)
                                              : cs.outlineVariant.withValues(alpha: 0.2),
                                        ),
                                      ),
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Text(
                                                m.username,
                                                style: TextStyle(
                                                  fontWeight: FontWeight.w800,
                                                  fontSize: 12,
                                                  color: roleCol,
                                                ),
                                              ),
                                              if (m.role != 'member') ...[
                                                const SizedBox(width: 6),
                                                Container(
                                                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                                                  decoration: BoxDecoration(
                                                    color: roleCol.withValues(alpha: 0.18),
                                                    borderRadius: BorderRadius.circular(99),
                                                  ),
                                                  child: Text(
                                                    m.role.toUpperCase(),
                                                    style: TextStyle(
                                                      fontSize: 9,
                                                      fontWeight: FontWeight.w900,
                                                      color: roleCol,
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ],
                                          ),
                                          const SizedBox(height: 4),
                                          Text(m.teks, style: const TextStyle(height: 1.35)),
                                          if (m.waktu.isNotEmpty) ...[
                                            const SizedBox(height: 4),
                                            Text(
                                              m.waktu,
                                              style: TextStyle(
                                                fontSize: 10,
                                                color: cs.onSurfaceVariant,
                                              ),
                                            ),
                                          ],
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                      ),
                    )
                : ref.watch(requestsProvider).when(
                      loading: () => const ListSkeleton(count: 6, height: 76),
                      error: (e, _) => Center(child: Text(ref.read(apiClientProvider).extractError(e))),
                      data: (reqs) => RefreshIndicator(
                        onRefresh: () async => ref.invalidate(requestsProvider),
                        child: ListView.builder(
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 110),
                          itemCount: reqs.length,
                          itemBuilder: (_, i) {
                            final r = reqs[i];
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: Card(
                                child: ListTile(
                                  title: Text(
                                    r.judul,
                                    style: const TextStyle(fontWeight: FontWeight.w800),
                                  ),
                                  subtitle: Text('${r.kategori} • oleh ${r.username}'),
                                  trailing: FilledButton.tonalIcon(
                                    onPressed: () async {
                                      try {
                                        await ref.read(apiClientProvider).upvoteRequest(r.id);
                                        ref.invalidate(requestsProvider);
                                      } catch (e) {
                                        if (!context.mounted) return;
                                        ScaffoldMessenger.of(context).showSnackBar(
                                          SnackBar(
                                            content: Text(ref.read(apiClientProvider).extractError(e)),
                                          ),
                                        );
                                      }
                                    },
                                    icon: const Icon(Icons.arrow_upward_rounded, size: 16),
                                    label: Text('${r.votes}'),
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ),
          ),
          if (_tab == 0 && me != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 98),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _msgCtrl,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _send(),
                      decoration: const InputDecoration(hintText: 'Tulis pesan komunitas...'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    onPressed: _sending ? null : _send,
                    icon: _sending
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.send_rounded),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
