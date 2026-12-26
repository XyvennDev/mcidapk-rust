import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../state/providers.dart';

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
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Silakan login di tab Profil untuk mengirim pesan.')),
      );
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final userAsync = ref.watch(currentUserProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Komunitas')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: SegmentedButton<int>(
              segments: const [
                ButtonSegment(value: 0, label: Text('Obrolan'), icon: Icon(Icons.chat_rounded)),
                ButtonSegment(value: 1, label: Text('Request'), icon: Icon(Icons.lightbulb_rounded)),
              ],
              selected: {_tab},
              onSelectionChanged: (s) => setState(() => _tab = s.first),
            ),
          ),
          Expanded(
            child: _tab == 0
                ? ref.watch(chatMessagesProvider).when(
                      loading: () => const Center(child: CircularProgressIndicator()),
                      error: (_, _) => const Center(child: Text('Gagal memuat obrolan.')),
                      data: (msgs) => RefreshIndicator(
                        onRefresh: () async => ref.invalidate(chatMessagesProvider),
                        child: ListView.builder(
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                          itemCount: msgs.length,
                          itemBuilder: (_, i) {
                            final m = msgs[i];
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
                                          Text(
                                            m.username,
                                            style: TextStyle(
                                              fontWeight: FontWeight.w800,
                                              color: cs.primary,
                                            ),
                                          ),
                                          const Spacer(),
                                          Text(
                                            m.waktu,
                                            style: TextStyle(
                                              fontSize: 11,
                                              color: cs.onSurfaceVariant,
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 6),
                                      Text(m.teks),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    )
                : ref.watch(requestsProvider).when(
                      loading: () => const Center(child: CircularProgressIndicator()),
                      error: (_, _) => const Center(child: Text('Gagal memuat request.')),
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
                                    style: const TextStyle(fontWeight: FontWeight.w700),
                                  ),
                                  subtitle: Text('${r.kategori} • oleh ${r.username}'),
                                  trailing: TextButton.icon(
                                    onPressed: () async {
                                      try {
                                        await ref.read(apiClientProvider).upvoteRequest(r.id);
                                        ref.invalidate(requestsProvider);
                                      } catch (_) {
                                        if (!context.mounted) return;
                                        ScaffoldMessenger.of(context).showSnackBar(
                                          const SnackBar(
                                            content: Text('Login dulu di tab Profil untuk vote.'),
                                          ),
                                        );
                                      }
                                    },
                                    icon: const Icon(Icons.arrow_upward_rounded, size: 18),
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
          if (_tab == 0 && userAsync.value != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 98),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _msgCtrl,
                      decoration: const InputDecoration(hintText: 'Tulis pesan...'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    onPressed: _sending ? null : _send,
                    icon: const Icon(Icons.send_rounded),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
