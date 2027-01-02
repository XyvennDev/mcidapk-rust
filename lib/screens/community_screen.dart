import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../core/config.dart';
import '../models/models.dart';
import '../state/providers.dart';
import '../widgets/auth_sheet.dart';
import '../widgets/modern_icons.dart';
import '../widgets/offline_state.dart';
import '../widgets/skeletons.dart';
import '../widgets/smart_image.dart';
import '../widgets/user_badges.dart';

class CommunityScreen extends ConsumerStatefulWidget {
  const CommunityScreen({super.key});

  @override
  ConsumerState<CommunityScreen> createState() => _CommunityScreenState();
}

class _CommunityScreenState extends ConsumerState<CommunityScreen> {
  int _tab = 0;
  final _msgCtrl = TextEditingController();
  bool _sending = false;
  ChatMessage? _replyingTo;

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
    if (text.isEmpty || _sending) return;
    setState(() => _sending = true);
    try {
      await ref.read(apiClientProvider).sendMessage(text, replyTo: _replyingTo);
      if (!mounted) return;
      _msgCtrl.clear();
      setState(() => _replyingTo = null);
      ref.invalidate(chatMessagesProvider);
    } catch (e) {
      if (!mounted) return;
      final msg = ref.read(apiClientProvider).extractError(e);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _openAuth() async {
    final ok = await showAuthSheet(context);
    if (ok == true) ref.invalidate(currentUserProvider);
  }

  Future<void> _confirmDeleteMessage(ChatMessage m) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (dCtx) => AlertDialog(
        title: const Text('Hapus Pesan?'),
        content: const Text('Pesan yang dihapus tidak dapat dikembalikan.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dCtx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dCtx, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    try {
      await ref.read(apiClientProvider).deleteMessage(m.id);
      if (!mounted) return;
      ref.invalidate(chatMessagesProvider);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pesan dihapus.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(ref.read(apiClientProvider).extractError(e))),
      );
    }
  }

  void _showMessageActions(ChatMessage m) {
    final me = ref.read(currentUserProvider).value;
    final canDelete = me != null &&
        (m.username.trim().toLowerCase() == me.username.trim().toLowerCase() ||
            m.username.trim().toLowerCase() == me.displayName.trim().toLowerCase() ||
            const {'admin', 'coadmin', 'moderator'}.contains(me.role.trim().toLowerCase()));
    showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const ModernIcon(ModernIconName.reply, size: 20),
                title: Text('Balas ${m.username}'),
                onTap: () {
                  Navigator.pop(ctx);
                  if (me == null) {
                    _openAuth();
                    return;
                  }
                  setState(() => _replyingTo = m);
                },
              ),
              ListTile(
                leading: const ModernIcon(ModernIconName.copy, size: 20),
                title: const Text('Salin Teks Pesan'),
                onTap: () {
                  Navigator.pop(ctx);
                  Clipboard.setData(ClipboardData(text: m.teks));
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Pesan disalin.')),
                  );
                },
              ),
              if (canDelete)
                ListTile(
                  leading: Icon(
                    Icons.delete_outline_rounded,
                    size: 21,
                    color: Theme.of(ctx).colorScheme.error,
                  ),
                  title: Text(
                    'Hapus Pesan',
                    style: TextStyle(color: Theme.of(ctx).colorScheme.error),
                  ),
                  onTap: () {
                    Navigator.pop(ctx);
                    _confirmDeleteMessage(m);
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _openRequestSheet() async {
    final me = ref.read(currentUserProvider).value;
    if (me == null) {
      await _openAuth();
      return;
    }
    final titleCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    String category = 'Addon';

    final created = await showModalBottomSheet<bool>(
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
            20,
            20,
            MediaQuery.of(ctx).viewInsets.bottom + 24,
          ),
          child: SingleChildScrollView(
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
      ),
    );
    titleCtrl.dispose();
    descCtrl.dispose();
    if (created == true) ref.invalidate(requestsProvider);
  }

  Widget _buildAvatar(ChatMessage m, Color roleCol) {
    if (m.avatar.isNotEmpty) {
      return ClipOval(
        child: SizedBox(
          width: 34,
          height: 34,
          child: SmartImage(url: m.avatar, fit: BoxFit.cover),
        ),
      );
    }
    return CircleAvatar(
      radius: 17,
      backgroundColor: roleCol.withValues(alpha: 0.2),
      child: Text(
        m.username.isNotEmpty ? m.username[0].toUpperCase() : 'M',
        style: TextStyle(color: roleCol, fontWeight: FontWeight.w900, fontSize: 13),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final me = ref.watch(currentUserProvider).value;
    final navSafeBottom = MediaQuery.of(context).padding.bottom;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Komunitas'),
        actions: [
          IconButton(
            tooltip: 'Muat ulang',
            onPressed: () {
              if (_tab == 0) {
                ref.invalidate(chatMessagesProvider);
              } else if (_tab == 1) {
                ref.invalidate(requestsProvider);
              } else {
                ref.invalidate(leaderboardProvider);
              }
            },
            icon: const Icon(Icons.refresh_rounded),
          ),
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
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
            child: SegmentedButton<int>(
              segments: const [
                ButtonSegment(
                  value: 0,
                  label: Text('Obrolan'),
                  icon: ModernIcon(ModernIconName.chat, size: 17),
                ),
                ButtonSegment(
                  value: 1,
                  label: Text('Request'),
                  icon: Icon(Icons.lightbulb_outline_rounded, size: 17),
                ),
                ButtonSegment(
                  value: 2,
                  label: Text('Rank'),
                  icon: Icon(Icons.emoji_events_outlined, size: 17),
                ),
              ],
              selected: {_tab},
              onSelectionChanged: (s) => setState(() => _tab = s.first),
            ),
          ),
          Expanded(
            child: _tab == 0
                ? ref.watch(chatMessagesProvider).when(
                      loading: () => const ListSkeleton(count: 6, height: 72),
                      error: (e, _) => OfflineStateView(
                        isOffline: ref.read(apiClientProvider).isOfflineError(e),
                        message: ref.read(apiClientProvider).extractError(e),
                        onRetry: () => ref.invalidate(chatMessagesProvider),
                      ),
                      data: (msgs) {
                        final uniqueSenders = msgs.map((e) => e.username.toLowerCase()).toSet().length;
                        return RefreshIndicator(
                          onRefresh: () async => ref.invalidate(chatMessagesProvider),
                          child: ListView.builder(
                            padding: const EdgeInsets.fromLTRB(14, 2, 14, 14),
                            itemCount: msgs.length + 1,
                            itemBuilder: (_, idx) {
                              if (idx == 0) {
                                return Container(
                                  margin: const EdgeInsets.only(bottom: 12),
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                  decoration: BoxDecoration(
                                    color: cs.surfaceContainerHigh.withValues(alpha: 0.7),
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(
                                      color: cs.outlineVariant.withValues(alpha: 0.2),
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 7,
                                        height: 7,
                                        decoration: const BoxDecoration(
                                          color: Color(0xFF10B981),
                                          shape: BoxShape.circle,
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          'Ruang Obrolan Umum • ${msgs.length} pesan • $uniqueSenders anggota aktif',
                                          style: TextStyle(
                                            fontSize: 11.5,
                                            color: cs.onSurfaceVariant,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              }

                              final i = idx - 1;
                              final m = msgs[i];
                              final prev = i > 0 ? msgs[i - 1] : null;
                              final dayLabel = formatWibDayHeader(m.createdAtMs);
                              final prevDayLabel =
                                  prev != null ? formatWibDayHeader(prev.createdAtMs) : '';
                              final showDay = dayLabel.isNotEmpty && dayLabel != prevDayLabel;
                              final isGrouped = !showDay &&
                                  prev != null &&
                                  prev.username.toLowerCase() == m.username.toLowerCase() &&
                                  prev.role == m.role;
                              final isMe = me != null &&
                                  (m.username.toLowerCase() == me.username.toLowerCase() ||
                                      m.username.toLowerCase() == me.displayName.toLowerCase());
                              final roleCol = _roleColor(m.role, cs);

                              return Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  if (showDay)
                                    Center(
                                      child: Container(
                                        margin: const EdgeInsets.symmetric(vertical: 10),
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 12,
                                          vertical: 4,
                                        ),
                                        decoration: BoxDecoration(
                                          color: cs.surfaceContainerHighest.withValues(alpha: 0.7),
                                          borderRadius: BorderRadius.circular(99),
                                        ),
                                        child: Text(
                                          dayLabel,
                                          style: TextStyle(
                                            fontSize: 10.5,
                                            fontWeight: FontWeight.w700,
                                            color: cs.onSurfaceVariant,
                                          ),
                                        ),
                                      ),
                                    ),
                                  Padding(
                                    padding: EdgeInsets.only(bottom: isGrouped ? 4 : 9),
                                    child: Row(
                                      mainAxisAlignment: isMe
                                          ? MainAxisAlignment.end
                                          : MainAxisAlignment.start,
                                      crossAxisAlignment: CrossAxisAlignment.end,
                                      children: [
                                        if (!isMe) ...[
                                          if (!isGrouped)
                                            _buildAvatar(m, roleCol)
                                          else
                                            const SizedBox(width: 34),
                                          const SizedBox(width: 8),
                                        ],
                                        Flexible(
                                          child: ConstrainedBox(
                                            constraints: BoxConstraints(
                                              maxWidth: MediaQuery.of(context).size.width * 0.74,
                                            ),
                                            child: GestureDetector(
                                              onLongPress: () => _showMessageActions(m),
                                              child: Container(
                                                padding: const EdgeInsets.symmetric(
                                                  horizontal: 12,
                                                  vertical: 8,
                                                ),
                                                decoration: BoxDecoration(
                                                  color: isMe
                                                      ? cs.primaryContainer
                                                      : Theme.of(context).cardTheme.color,
                                                  borderRadius: BorderRadius.only(
                                                    topLeft: const Radius.circular(17),
                                                    topRight: const Radius.circular(17),
                                                    bottomLeft: Radius.circular(isMe ? 17 : 5),
                                                    bottomRight: Radius.circular(isMe ? 5 : 17),
                                                  ),
                                                  border: Border.all(
                                                    color: isMe
                                                        ? cs.primary.withValues(alpha: 0.35)
                                                        : cs.outlineVariant.withValues(alpha: 0.22),
                                                  ),
                                                ),
                                                child: Column(
                                                  crossAxisAlignment: CrossAxisAlignment.start,
                                                  mainAxisSize: MainAxisSize.min,
                                                  children: [
                                                    if (!isGrouped && !isMe) ...[
                                                      Row(
                                                        mainAxisSize: MainAxisSize.min,
                                                        children: [
                                                          Flexible(
                                                            child: Text(
                                                              m.username,
                                                              overflow: TextOverflow.ellipsis,
                                                              style: TextStyle(
                                                                fontWeight: FontWeight.w800,
                                                                fontSize: 11.5,
                                                                color: roleCol,
                                                              ),
                                                            ),
                                                          ),
                                                          if (m.role != 'member') ...[
                                                            const SizedBox(width: 5),
                                                            Container(
                                                              padding: const EdgeInsets.symmetric(
                                                                horizontal: 5,
                                                                vertical: 1,
                                                              ),
                                                              decoration: BoxDecoration(
                                                                color: roleCol.withValues(alpha: 0.16),
                                                                borderRadius:
                                                                    BorderRadius.circular(99),
                                                              ),
                                                              child: Text(
                                                                m.role.toUpperCase(),
                                                                style: TextStyle(
                                                                  fontSize: 8.5,
                                                                  fontWeight: FontWeight.w900,
                                                                  color: roleCol,
                                                                ),
                                                              ),
                                                            ),
                                                          ],
                                                          if (VerifiedCheck.colorFor(m.verifiedBadge) != null) ...[
                                                            const SizedBox(width: 4),
                                                            VerifiedCheck(badge: m.verifiedBadge, size: 13),
                                                          ],
                                                        ],
                                                      ),
                                                      const SizedBox(height: 2),
                                                    ],
                                                    if (m.hasReply) ...[
                                                      Container(
                                                        margin: const EdgeInsets.only(bottom: 5),
                                                        padding: const EdgeInsets.symmetric(
                                                          horizontal: 8,
                                                          vertical: 4,
                                                        ),
                                                        decoration: BoxDecoration(
                                                          color: cs.surface.withValues(alpha: 0.45),
                                                          border: Border(
                                                            left: BorderSide(
                                                              color: roleCol,
                                                              width: 2.5,
                                                            ),
                                                          ),
                                                          borderRadius: const BorderRadius.horizontal(
                                                            right: Radius.circular(6),
                                                          ),
                                                        ),
                                                        child: Column(
                                                          crossAxisAlignment:
                                                              CrossAxisAlignment.start,
                                                          mainAxisSize: MainAxisSize.min,
                                                          children: [
                                                            if (m.replyToName.isNotEmpty)
                                                              Text(
                                                                m.replyToName,
                                                                style: TextStyle(
                                                                  fontSize: 10,
                                                                  fontWeight: FontWeight.w800,
                                                                  color: roleCol,
                                                                ),
                                                              ),
                                                            Text(
                                                              m.replyToText,
                                                              maxLines: 1,
                                                              overflow: TextOverflow.ellipsis,
                                                              style: TextStyle(
                                                                fontSize: 11,
                                                                color: cs.onSurfaceVariant,
                                                              ),
                                                            ),
                                                          ],
                                                        ),
                                                      ),
                                                    ],
                                                    Wrap(
                                                      alignment: WrapAlignment.end,
                                                      crossAxisAlignment: WrapCrossAlignment.end,
                                                      spacing: 8,
                                                      children: [
                                                        Text(
                                                          m.teks,
                                                          style: const TextStyle(height: 1.32),
                                                        ),
                                                        if (m.waktu.isNotEmpty)
                                                          Text(
                                                            m.waktu,
                                                            style: TextStyle(
                                                              fontSize: 9.5,
                                                              color: cs.onSurfaceVariant,
                                                            ),
                                                          ),
                                                      ],
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                        if (!isMe)
                                          IconButton(
                                            tooltip: 'Balas',
                                            padding: const EdgeInsets.only(left: 2),
                                            constraints: const BoxConstraints(
                                              minWidth: 28,
                                              minHeight: 28,
                                            ),
                                            icon: ModernIcon(
                                              ModernIconName.reply,
                                              size: 15,
                                              color: cs.onSurfaceVariant.withValues(alpha: 0.7),
                                            ),
                                            onPressed: () {
                                              if (me == null) {
                                                _openAuth();
                                                return;
                                              }
                                              setState(() => _replyingTo = m);
                                            },
                                          ),
                                      ],
                                    ),
                                  ),
                                ],
                              );
                            },
                          ),
                        );
                      },
                    )
                : _tab == 2
                    ? ref.watch(leaderboardProvider).when(
                          loading: () => const ListSkeleton(count: 6, height: 72),
                          error: (e, _) => OfflineStateView(
                            isOffline: ref.read(apiClientProvider).isOfflineError(e),
                            message: ref.read(apiClientProvider).extractError(e),
                            onRetry: () => ref.invalidate(leaderboardProvider),
                          ),
                          data: (lb) {
                            final entries = [
                              ...(lb['creators'] ?? const <LeaderboardEntry>[]),
                              if ((lb['creators'] ?? const []).isEmpty)
                                ...(lb['members'] ?? const <LeaderboardEntry>[]),
                            ];
                            return RefreshIndicator(
                              onRefresh: () async => ref.invalidate(leaderboardProvider),
                              child: entries.isEmpty
                                  ? ListView(
                                      padding: const EdgeInsets.all(28),
                                      children: const [
                                        SizedBox(height: 60),
                                        Icon(Icons.emoji_events_outlined, size: 44, color: Colors.grey),
                                        SizedBox(height: 8),
                                        Text('Belum ada data peringkat.', textAlign: TextAlign.center),
                                      ],
                                    )
                                  : ListView.builder(
                                      padding: EdgeInsets.fromLTRB(16, 4, 16, 112 + navSafeBottom),
                                      itemCount: entries.length,
                                      itemBuilder: (_, i) {
                                        final e = entries[i];
                                        final rank = i + 1;
                                        final medalColor = rank == 1
                                            ? const Color(0xFFF59E0B)
                                            : rank == 2
                                                ? const Color(0xFF94A3B8)
                                                : rank == 3
                                                    ? const Color(0xFFB45309)
                                                    : cs.surfaceContainerHighest;
                                        return Padding(
                                          padding: const EdgeInsets.only(bottom: 10),
                                          child: Card(
                                            child: ListTile(
                                              leading: CircleAvatar(
                                                backgroundColor: medalColor,
                                                foregroundColor: rank <= 3 ? Colors.white : cs.onSurface,
                                                child: Text(
                                                  '#$rank',
                                                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w900),
                                                ),
                                              ),
                                              title: Wrap(
                                                crossAxisAlignment: WrapCrossAlignment.center,
                                                spacing: 4,
                                                children: [
                                                  Text(e.displayName, style: const TextStyle(fontWeight: FontWeight.w800)),
                                                  VerifiedCheck(badge: e.verifiedBadge, size: 14),
                                                  RolePill(role: e.role),
                                                ],
                                              ),
                                              subtitle: Text(
                                                e.downloads > 0
                                                    ? '${e.downloads} unduhan • ${e.itemsCount} karya'
                                                    : 'Level ${e.level} • ${e.exp} EXP',
                                              ),
                                            ),
                                          ),
                                        );
                                      },
                                    ),
                            );
                          },
                        )
                    : ref.watch(requestsProvider).when(
                          loading: () => const ListSkeleton(count: 6, height: 76),
                          error: (e, _) => OfflineStateView(
                            isOffline: ref.read(apiClientProvider).isOfflineError(e),
                            message: ref.read(apiClientProvider).extractError(e),
                            onRetry: () => ref.invalidate(requestsProvider),
                          ),
                      data: (reqs) => RefreshIndicator(
                        onRefresh: () async => ref.invalidate(requestsProvider),
                        child: ListView.builder(
                          padding: EdgeInsets.fromLTRB(16, 4, 16, 112 + navSafeBottom),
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
                                            content: Text(
                                              ref.read(apiClientProvider).extractError(e),
                                            ),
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
          if (_tab == 0)
            Padding(
              padding: EdgeInsets.fromLTRB(14, 4, 14, 96 + navSafeBottom),
              child: me != null
                  ? Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (_replyingTo != null)
                          Container(
                            margin: const EdgeInsets.only(bottom: 6),
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                            decoration: BoxDecoration(
                              color: cs.surfaceContainerHigh,
                              borderRadius: BorderRadius.circular(14),
                              border: Border(
                                left: BorderSide(color: cs.primary, width: 3),
                              ),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Membalas ${_replyingTo!.username}',
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w800,
                                          color: cs.primary,
                                        ),
                                      ),
                                      Text(
                                        _replyingTo!.teks,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(fontSize: 11.5, color: cs.onSurfaceVariant),
                                      ),
                                    ],
                                  ),
                                ),
                                IconButton(
                                  constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
                                  padding: EdgeInsets.zero,
                                  icon: const Icon(Icons.close_rounded, size: 18),
                                  onPressed: () => setState(() => _replyingTo = null),
                                ),
                              ],
                            ),
                          ),
                        Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: _msgCtrl,
                                textInputAction: TextInputAction.send,
                                onSubmitted: (_) => _send(),
                                decoration: const InputDecoration(
                                  hintText: 'Tulis pesan komunitas...',
                                  contentPadding:
                                      EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                                ),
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
                                  : ModernIcon(
                                      ModernIconName.send,
                                      size: 19,
                                      color: cs.onPrimary,
                                      active: true,
                                    ),
                            ),
                          ],
                        ),
                      ],
                    )
                  : Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      decoration: BoxDecoration(
                        color: cs.surfaceContainerHigh,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: cs.outlineVariant.withValues(alpha: 0.25)),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.lock_outline_rounded, size: 18, color: cs.onSurfaceVariant),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Masuk dulu untuk ikut obrolan & membalas.',
                              style: TextStyle(fontSize: 13, color: cs.onSurfaceVariant),
                            ),
                          ),
                          FilledButton.tonal(
                            onPressed: _openAuth,
                            child: const Text('Masuk'),
                          ),
                        ],
                      ),
                    ),
            ),
        ],
      ),
    );
  }
}
