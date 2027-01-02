import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/config.dart';
import '../core/rust_bridge.dart';
import '../state/providers.dart';

String _formatBytes(num? raw) {
  final n = (raw ?? 0).toDouble();
  if (n < 1024) return '${n.round()} B';
  if (n < 1024 * 1024) return '${(n / 1024).toStringAsFixed(1)} KB';
  if (n < 1024 * 1024 * 1024) {
    return '${(n / (1024 * 1024)).toStringAsFixed(n >= 100 * 1024 * 1024 ? 1 : 2)} MB';
  }
  return '${(n / (1024 * 1024 * 1024)).toStringAsFixed(2)} GB';
}

class AdminPanelScreen extends ConsumerStatefulWidget {
  const AdminPanelScreen({super.key, required this.role});

  final String role;

  @override
  ConsumerState<AdminPanelScreen> createState() => _AdminPanelScreenState();
}

class _AdminPanelScreenState extends ConsumerState<AdminPanelScreen>
    with SingleTickerProviderStateMixin {
  late final bool _canManageStorage =
      widget.role.toLowerCase() == 'admin' || widget.role.toLowerCase() == 'coadmin';

  late final TabController _tabs = TabController(
    length: _canManageStorage ? 3 : 2,
    vsync: this,
  );

  bool _loadingSubs = true;
  bool _loadingMembers = true;
  int _memberPage = 1;
  int _memberTotalPages = 1;
  int _memberTotal = 0;
  List<Map<String, dynamic>> _members = const [];
  bool _loadingStorage = true;
  List<Map<String, dynamic>> _subs = const [];
  List<Map<String, dynamic>> _accounts = const [];
  List<Map<String, dynamic>> _envProviders = const [];
  final Map<String, Map<String, dynamic>> _usageMap = {};
  final Map<String, String> _busyAction = {};

  @override
  void initState() {
    super.initState();
    _loadSubs();
    _loadMembers();
    if (_canManageStorage) _loadStorage();
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  Future<void> _loadSubs() async {
    setState(() => _loadingSubs = true);
    try {
      final list = await ref.read(apiClientProvider).fetchSubmissions();
      if (!mounted) return;
      setState(() => _subs = list);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(ref.read(apiClientProvider).extractError(e))),
      );
    } finally {
      if (mounted) setState(() => _loadingSubs = false);
    }
  }

  Future<void> _loadStorage() async {
    setState(() => _loadingStorage = true);
    try {
      final api = ref.read(apiClientProvider);
      final results = await Future.wait([
        api.fetchStorageAccounts(),
        api.fetchStorageEnvStatus(),
      ]);
      if (!mounted) return;
      setState(() {
        _accounts = results[0];
        _envProviders = results[1];
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(ref.read(apiClientProvider).extractError(e))),
      );
    } finally {
      if (mounted) setState(() => _loadingStorage = false);
    }
  }

  Future<void> _approveSub(Map<String, dynamic> sub) async {
    final id = (sub['id'] ?? '').toString();
    if (id.isEmpty || _busyAction[id] != null) return;
    setState(() => _busyAction[id] = 'approve');
    try {
      await ref.read(apiClientProvider).approveSubmission(id);
      ref.invalidate(itemsProvider);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Ajuan "${sub['judul'] ?? ''}" disetujui & tayang!')),
      );
      await _loadSubs();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(ref.read(apiClientProvider).extractError(e))),
      );
    } finally {
      if (mounted) setState(() => _busyAction.remove(id));
    }
  }

  Future<void> _rejectSub(Map<String, dynamic> sub) async {
    final id = (sub['id'] ?? '').toString();
    if (id.isEmpty || _busyAction[id] != null) return;
    final noteCtrl = TextEditingController();
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Tolak Ajuan'),
        content: TextField(
          controller: noteCtrl,
          maxLines: 3,
          decoration: const InputDecoration(
            labelText: 'Catatan (opsional)',
            hintText: 'Misal: link rusak atau deskripsi kurang jelas',
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: const Color(0xFFEF4444)),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Tolak'),
          ),
        ],
      ),
    );
    final note = noteCtrl.text.trim();
    noteCtrl.dispose();
    if (confirm != true) return;

    setState(() => _busyAction[id] = 'reject');
    try {
      await ref.read(apiClientProvider).rejectSubmission(id, note);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Ajuan "${sub['judul'] ?? ''}" ditolak.')),
      );
      await _loadSubs();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(ref.read(apiClientProvider).extractError(e))),
      );
    } finally {
      if (mounted) setState(() => _busyAction.remove(id));
    }
  }

  Future<void> _checkUsage(String targetId, String label) async {
    if (_busyAction[targetId] != null) return;
    setState(() => _busyAction[targetId] = 'usage');
    try {
      final res = await ref.read(apiClientProvider).checkStorageUsage(targetId);
      if (!mounted) return;
      setState(() => _usageMap[targetId] = res);
      if (res['ok'] == true) {
        final used = _formatBytes(res['usedBytes'] as num?);
        final quota = res['quotaGb'] ?? 10;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Kapasitas $label: $used / $quota GB terpakai.')),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text((res['detail'] ?? 'Gagal cek kapasitas.').toString())),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(ref.read(apiClientProvider).extractError(e))),
      );
    } finally {
      if (mounted) setState(() => _busyAction.remove(targetId));
    }
  }

  Future<void> _checkConnection(String targetId, String label) async {
    if (_busyAction[targetId] != null) return;
    setState(() => _busyAction[targetId] = 'check');
    try {
      final res = await ref.read(apiClientProvider).checkStorageConnection(targetId);
      if (!mounted) return;
      final ok = res['ok'] == true;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            ok ? 'Semua cek koneksi $label lolos!' : 'Ada langkah cek koneksi $label yang gagal.',
          ),
        ),
      );
      if (ok) {
        await _checkUsage(targetId, label);
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(ref.read(apiClientProvider).extractError(e))),
      );
    } finally {
      if (mounted) setState(() => _busyAction.remove(targetId));
    }
  }

  Widget _buildSubmissionsTab() {
    if (_loadingSubs) {
      return const Center(child: CircularProgressIndicator());
    }
    final pending = _subs
        .where((s) => (s['status'] ?? 'pending').toString().toLowerCase() == 'pending')
        .toList();
    if (pending.isEmpty) {
      return RefreshIndicator(
        onRefresh: _loadSubs,
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: const [
            SizedBox(height: 80),
            Icon(Icons.inbox_rounded, size: 48, color: Colors.grey),
            SizedBox(height: 12),
            Text(
              'Tidak ada ajuan pending saat ini.',
              textAlign: TextAlign.center,
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
          ],
        ),
      );
    }
    return RefreshIndicator(
      onRefresh: _loadSubs,
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
        itemCount: pending.length,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (_, idx) {
          final sub = pending[idx];
          final id = (sub['id'] ?? '').toString();
          final judul = (sub['judul'] ?? 'Tanpa Judul').toString();
          final kategori = (sub['kategori'] ?? 'Addon').toString();
          final by = (sub['submittedBy'] ?? 'member').toString();
          final ukuran = (sub['ukuran'] ?? '').toString();
          final desk = (sub['desk'] ?? '').toString();
          final link = (sub['link'] ?? '').toString();
          final busy = _busyAction[id];
          final isDirect = AppConfig.isDirectDownloadUrl(link);

          return Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          judul,
                          style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w900),
                        ),
                      ),
                      Chip(
                        label: Text(kategori, style: const TextStyle(fontSize: 11)),
                        visualDensity: VisualDensity.compact,
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      Text('Dari member @$by', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                      if (ukuran.isNotEmpty)
                        Text('• $ukuran', style: const TextStyle(fontSize: 12)),
                      if (isDirect)
                        const Text(
                          '• Direct Download',
                          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Color(0xFF0284C7)),
                        ),
                    ],
                  ),
                  if (desk.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(desk, maxLines: 3, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12.5)),
                  ],
                  if (link.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    InkWell(
                      onTap: () {
                        final safe = RustCore.instance.validateUrl(AppConfig.resolveUrl(link));
                        if (safe != null) {
                          launchUrl(Uri.parse(safe), mode: LaunchMode.externalApplication);
                        }
                      },
                      child: Text(
                        link,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: Color(0xFF0D9488),
                          decoration: TextDecoration.underline,
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: busy != null ? null : () => _rejectSub(sub),
                          style: OutlinedButton.styleFrom(foregroundColor: const Color(0xFFEF4444)),
                          child: Text(busy == 'reject' ? 'Menolak…' : 'Tolak'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: FilledButton(
                          onPressed: busy != null ? null : () => _approveSub(sub),
                          child: Text(busy == 'approve' ? 'Menyetujui…' : 'Setujui'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildUsageBar(String targetId, num? defaultQuotaGb) {
    final u = _usageMap[targetId];
    if (u == null) {
      return Text(
        'Target kuota: ${defaultQuotaGb ?? 10} GB • Ketuk "Cek Kapasitas" untuk melihat isi & sisa.',
        style: const TextStyle(fontSize: 11.5, color: Colors.grey),
      );
    }
    if (u['ok'] != true) {
      return Text(
        (u['detail'] ?? 'Gagal mengecek kapasitas.').toString(),
        style: const TextStyle(fontSize: 11.5, color: Color(0xFFEF4444)),
      );
    }
    final pct = ((u['percent'] as num?)?.toDouble() ?? 0).clamp(0.0, 100.0);
    final Color barColor = pct > 90
        ? const Color(0xFFEF4444)
        : pct >= 75
            ? const Color(0xFFF59E0B)
            : const Color(0xFF10B981);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Terpakai: ${_formatBytes(u['usedBytes'] as num?)} / ${u['quotaGb'] ?? 10} GB',
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
            ),
            Text(
              '${pct.toStringAsFixed(1)}%',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w900, color: barColor),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(99),
          child: LinearProgressIndicator(
            value: pct / 100.0,
            minHeight: 9,
            color: barColor,
            backgroundColor: Colors.grey.withValues(alpha: 0.25),
          ),
        ),
        const SizedBox(height: 6),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Sisa: ${_formatBytes(u['remainingBytes'] as num?)}',
              style: const TextStyle(fontSize: 11.5),
            ),
            Text(
              '${u['truncated'] == true ? '≥ ' : ''}${u['objectCount'] ?? 0} file',
              style: const TextStyle(fontSize: 11.5),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildStorageCard({
    required String id,
    required String label,
    required String subtitle,
    required String bucket,
    required String region,
    num? quotaGb,
  }) {
    final busy = _busyAction[id];
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w900)),
            const SizedBox(height: 2),
            Text(subtitle, style: const TextStyle(fontSize: 11.5, color: Colors.grey)),
            const SizedBox(height: 6),
            Text('Bucket: $bucket • Region: $region', style: const TextStyle(fontSize: 12)),
            const SizedBox(height: 10),
            _buildUsageBar(id, quotaGb),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: busy != null ? null : () => _checkConnection(id, label),
                    icon: const Icon(Icons.verified_user_outlined, size: 16),
                    label: Text(busy == 'check' ? 'Mengecek…' : 'Tes Koneksi'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: FilledButton.tonalIcon(
                    onPressed: busy != null ? null : () => _checkUsage(id, label),
                    icon: const Icon(Icons.storage_rounded, size: 16),
                    label: Text(busy == 'usage' ? 'Menghitung…' : 'Cek Kapasitas'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStorageTab() {
    if (_loadingStorage) {
      return const Center(child: CircularProgressIndicator());
    }
    final configuredEnv = _envProviders.where((p) => p['configured'] == true).toList();
    return RefreshIndicator(
      onRefresh: _loadStorage,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
        children: [
          if (_accounts.isEmpty && configuredEnv.isEmpty)
            const Padding(
              padding: EdgeInsets.only(top: 80),
              child: Text(
                'Belum ada storage aktif. Tambah dari Web → Admin → Storage.',
                textAlign: TextAlign.center,
              ),
            ),
          for (final acc in _accounts) ...[
            _buildStorageCard(
              id: (acc['id'] ?? '').toString(),
              label: (acc['label'] ?? 'Storage').toString(),
              subtitle: '${(acc['providerType'] ?? 's3').toString().toUpperCase()} • ${acc['enabled'] == true ? 'Aktif' : 'Nonaktif'}',
              bucket: (acc['bucket'] ?? '-').toString(),
              region: (acc['region'] ?? '-').toString(),
              quotaGb: acc['quotaGb'] as num?,
            ),
            const SizedBox(height: 10),
          ],
          for (final env in configuredEnv) ...[
            _buildStorageCard(
              id: (env['id'] ?? '').toString(),
              label: (env['label'] ?? 'Env Storage').toString(),
              subtitle: 'Environment Vercel',
              bucket: (env['bucket'] ?? '-').toString(),
              region: (env['region'] ?? '-').toString(),
              quotaGb: env['quotaGb'] as num?,
            ),
            const SizedBox(height: 10),
          ],
        ],
      ),
    );
  }


  Future<void> _loadMembers({int? page}) async {
    final targetPage = page ?? _memberPage;
    setState(() => _loadingMembers = true);
    try {
      final res = await ref.read(apiClientProvider).fetchAdminUsersPage(
            page: targetPage,
            limit: 15,
          );
      if (!mounted) return;
      final rawItems = res['items'];
      final list = rawItems is List
          ? rawItems.whereType<Map<String, dynamic>>().toList()
          : const <Map<String, dynamic>>[];
      setState(() {
        _members = list;
        _memberPage = (res['page'] is num) ? (res['page'] as num).toInt() : targetPage;
        _memberTotalPages = (res['totalPages'] is num) ? (res['totalPages'] as num).toInt() : 1;
        _memberTotal = (res['total'] is num) ? (res['total'] as num).toInt() : list.length;
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(ref.read(apiClientProvider).extractError(e))),
      );
    } finally {
      if (mounted) setState(() => _loadingMembers = false);
    }
  }

  Widget _buildMembersTab() {
    if (_loadingMembers) {
      return const Center(child: CircularProgressIndicator());
    }
    return RefreshIndicator(
      onRefresh: () => _loadMembers(page: _memberPage),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
        children: [
          Text(
            'Total $_memberTotal member • Halaman $_memberPage / $_memberTotalPages',
            style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: Colors.grey),
          ),
          const SizedBox(height: 10),
          for (final u in _members) ...[
            Card(
              child: ListTile(
                title: Text(
                  '${(u['displayName'] ?? u['username'] ?? 'Member')} (@${u['username'] ?? '-'})',
                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
                ),
                subtitle: Text(
                  () {
                    final role = (u['role'] ?? 'member').toString().toUpperCase();
                    final email = (u['email'] ?? '').toString().trim();
                    final verified = u['emailVerified'] == true;
                    final emailStatus = email.isEmpty
                        ? 'Email Kosong'
                        : (verified ? 'Email Terverifikasi' : 'Belum Verifikasi');
                    return '$role • $emailStatus';
                  }(),
                  style: const TextStyle(fontSize: 12),
                ),
              ),
            ),
            const SizedBox(height: 8),
          ],
          if (_memberTotalPages > 1) ...[
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                OutlinedButton(
                  onPressed: _memberPage > 1 ? () => _loadMembers(page: _memberPage - 1) : null,
                  child: const Text('Sebelumnya'),
                ),
                Text('$_memberPage / $_memberTotalPages', style: const TextStyle(fontWeight: FontWeight.w800)),
                OutlinedButton(
                  onPressed: _memberPage < _memberTotalPages
                      ? () => _loadMembers(page: _memberPage + 1)
                      : null,
                  child: const Text('Berikutnya'),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Panel Admin'),
        bottom: TabBar(
          controller: _tabs,
          tabs: [
            const Tab(text: 'Ajuan'),
            const Tab(text: 'Member'),
            if (_canManageStorage) const Tab(text: 'Storage'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabs,
        children: [
          _buildSubmissionsTab(),
          _buildMembersTab(),
          if (_canManageStorage) _buildStorageTab(),
        ],
      ),
    );
  }
}
