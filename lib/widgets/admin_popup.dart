import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/config.dart';
import '../core/rust_bridge.dart';
import '../state/providers.dart';

class AdminPopupSheet extends ConsumerStatefulWidget {
  const AdminPopupSheet({super.key, required this.role});
  final String role;

  @override
  ConsumerState<AdminPopupSheet> createState() => _AdminPopupSheetState();
}

class _AdminPopupSheetState extends ConsumerState<AdminPopupSheet> {
  Map<String, dynamic>? _health;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final h = await ref.read(apiClientProvider).fetchHealth();
      if (mounted) {
        setState(() {
          _health = h;
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final statusOk = _health?['status'] == 'ok';
    final rlBackend = (_health?['rateLimit'] is Map)
        ? (_health!['rateLimit']['backend'] ?? 'memory').toString()
        : 'unknown';
    final qstashOn = (_health?['qstash'] is Map) && _health!['qstash']['configured'] == true;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 42,
              height: 4,
              decoration: BoxDecoration(
                color: cs.outlineVariant,
                borderRadius: BorderRadius.circular(99),
              ),
            ),
          ),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  cs.primary.withValues(alpha: 0.25),
                  const Color(0xFF0F766E).withValues(alpha: 0.15),
                ],
              ),
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: cs.primary.withValues(alpha: 0.35)),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: cs.primary,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Icon(Icons.admin_panel_settings_rounded, color: Colors.black),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Admin Control Center',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900),
                      ),
                      Text(
                        'Role aktif: ${widget.role.toUpperCase()}',
                        style: TextStyle(fontSize: 12, color: cs.primary, fontWeight: FontWeight.w700),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          if (_loading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 24),
              child: Center(child: CircularProgressIndicator()),
            )
          else ...[
            Row(
              children: [
                Expanded(
                  child: _statTile(
                    cs,
                    'Server',
                    statusOk ? 'ONLINE' : 'CEK',
                    statusOk ? const Color(0xFF10B981) : cs.error,
                    Icons.dns_rounded,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _statTile(
                    cs,
                    'Rate Limit',
                    rlBackend.toUpperCase(),
                    cs.primary,
                    Icons.shield_rounded,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _statTile(
                    cs,
                    'QStash',
                    qstashOn ? 'AKTIF' : 'OFF',
                    qstashOn ? const Color(0xFF10B981) : cs.onSurfaceVariant,
                    Icons.bolt_rounded,
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () {
                    setState(() => _loading = true);
                    _load();
                  },
                  icon: const Icon(Icons.refresh_rounded, size: 18),
                  label: const Text('Refresh'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 2,
                child: FilledButton.icon(
                  onPressed: () async {
                    final safe = RustCore.instance.validateUrl('${AppConfig.apiBaseUrl}/admin');
                    if (safe == null) return;
                    try {
                      await launchUrl(
                        Uri.parse(safe),
                        mode: LaunchMode.externalApplication,
                      );
                    } catch (_) {}
                  },
                  icon: const Icon(Icons.open_in_new_rounded, size: 18),
                  label: const Text('Buka Panel Web'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _statTile(ColorScheme cs, String label, String val, Color color, IconData icon) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: cs.surfaceContainerHighest.withValues(alpha: 0.4),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        children: [
          Icon(icon, size: 20, color: color),
          const SizedBox(height: 6),
          Text(val, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w900, color: color)),
          Text(label, style: TextStyle(fontSize: 10, color: cs.onSurfaceVariant)),
        ],
      ),
    );
  }
}
