import '../widgets/ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/config.dart';
import '../core/rust_bridge.dart';
import '../state/providers.dart';
import '../widgets/update_sheet.dart';

class AboutScreen extends ConsumerStatefulWidget {
  const AboutScreen({super.key});

  @override
  ConsumerState<AboutScreen> createState() => _AboutScreenState();
}

class _AboutScreenState extends ConsumerState<AboutScreen> {
  String _version = '-';
  bool _checking = false;

  @override
  void initState() {
    super.initState();
    _loadVersion();
  }

  Future<void> _loadVersion() async {
    final v = await ref.read(updaterServiceProvider).currentVersion();
    if (mounted) setState(() => _version = v);
  }

  Future<void> _checkUpdate() async {
    setState(() => _checking = true);
    try {
      final info = await ref.read(updaterServiceProvider).checkForUpdate();
      if (!mounted) return;
      if (info == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Aplikasi sudah versi terbaru.')),
        );
      } else {
        showUpdateDialog(context, info);
      }
    } catch (e) {
      if (!mounted) return;
      final msg = ref.read(apiClientProvider).extractError(
            e,
            fallback: 'Gagal mengecek update saat ini.',
          );
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
    } finally {
      if (mounted) setState(() => _checking = false);
    }
  }

  Future<void> _openUrl(String url) async {
    final safe = RustCore.instance.validateUrl(url);
    if (safe == null) return;
    try {
      await launchUrl(Uri.parse(safe), mode: LaunchMode.externalApplication);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tidak dapat membuka tautan.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final rustActive = RustCore.instance.isAvailable;

    return Scaffold(
      appBar: HeroBar(title: const Text('Tentang Aplikasi')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 36),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
              child: Column(
                children: [
                  Container(
                    width: 78,
                    height: 78,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(22),
                      boxShadow: [
                        BoxShadow(
                          color: cs.primary.withValues(alpha: 0.25),
                          blurRadius: 18,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(22),
                      child: Image.asset(
                        'assets/images/logo.png',
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => ColoredBox(
                          color: cs.primaryContainer,
                          child: Icon(Icons.extension_rounded, size: 38, color: cs.onPrimaryContainer),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    AppConfig.appName,
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Hub Download Addon, Map, Texture Pack, Skin & Aplikasi Minecraft Indonesia',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 13, color: cs.onSurfaceVariant, height: 1.4),
                  ),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                    decoration: BoxDecoration(
                      color: cs.primaryContainer,
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: Text(
                      'Versi v$_version',
                      style: TextStyle(
                        color: cs.onPrimaryContainer,
                        fontWeight: FontWeight.w800,
                        fontSize: 13,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    onPressed: _checking ? null : _checkUpdate,
                    icon: _checking
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.system_update_rounded, size: 18),
                    label: const Text('Cek Pembaruan'),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          const Padding(
            padding: EdgeInsets.only(left: 4, bottom: 8),
            child: Text(
              'Informasi Sistem',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
            ),
          ),
          Card(
            child: Column(
              children: [
                NiceTile(
                  leading: Icon(Icons.tag_rounded, color: cs.primary),
                  title: const Text('Versi Aplikasi'),
                  trailing: Text('v$_version',
                      style: const TextStyle(fontWeight: FontWeight.w700)),
                ),
                const Divider(height: 1),
                NiceTile(
                  leading: Icon(Icons.verified_outlined, color: cs.primary),
                  title: const Text('Package ID'),
                  trailing: Text(
                    'id.web.mcid.hub',
                    style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant),
                  ),
                ),
                const Divider(height: 1),
                NiceTile(
                  leading: Icon(Icons.memory_rounded, color: cs.primary),
                  title: const Text('Rust Native Core'),
                  trailing: Text(
                    rustActive ? 'Aktif (${RustCore.instance.coreVersion()})' : 'Fallback Dart',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: rustActive ? const Color(0xFF10B981) : cs.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          const Padding(
            padding: EdgeInsets.only(left: 4, bottom: 8),
            child: Text(
              'Tautan Resmi',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
            ),
          ),
          Card(
            child: Column(
              children: [
                NiceTile(
                  leading: Icon(Icons.language_rounded, color: cs.primary),
                  title: const Text('Website Resmi'),
                  subtitle: const Text('hub.mcid.web.id'),
                  trailing: const Icon(Icons.open_in_new_rounded, size: 18),
                  onTap: () => _openUrl(AppConfig.apiBaseUrl),
                ),
                const Divider(height: 1),
                NiceTile(
                  leading: Icon(Icons.download_for_offline_rounded, color: cs.primary),
                  title: const Text('Halaman Download APK'),
                  subtitle: const Text('hub.mcid.web.id/download'),
                  trailing: const Icon(Icons.open_in_new_rounded, size: 18),
                  onTap: () => _openUrl('${AppConfig.apiBaseUrl}/download'),
                ),
                const Divider(height: 1),
                NiceTile(
                  leading: Icon(Icons.code_rounded, color: cs.primary),
                  title: const Text('Source Code Open-Source'),
                  subtitle: const Text('github.com/${AppConfig.githubRepo}'),
                  trailing: const Icon(Icons.open_in_new_rounded, size: 18),
                  onTap: () => _openUrl('https://github.com/${AppConfig.githubRepo}'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          Center(
            child: Text(
              '© 2026 Mcid Hub. All rights reserved.',
              style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant),
            ),
          ),
        ],
      ),
    );
  }
}
