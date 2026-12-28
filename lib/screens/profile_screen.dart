import '../widgets/ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/config.dart';
import '../core/rust_bridge.dart';
import '../models/models.dart';
import '../state/providers.dart';
import '../widgets/admin_popup.dart';
import '../widgets/auth_sheet.dart';
import '../widgets/modern_icons.dart';
import '../widgets/smart_image.dart';
import '../widgets/user_badges.dart';
import 'admin_panel_screen.dart';
import 'bookmarks_screen.dart';
import 'settings_screen.dart';
import 'studio_screen.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  bool _isStaff(String role) =>
      role == 'admin' || role == 'coadmin' || role == 'moderator';

  bool _canUseStudio(String role) => _isStaff(role) || role == 'creator';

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

  Future<void> _openAdminPopup(String role) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (_) => AdminPopupSheet(role: role),
    );
  }

  Future<void> _openAvatarEditor(McidUser user) async {
    final ctrl = TextEditingController(text: user.avatar);
    bool busy = false;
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
            20,
            20,
            MediaQuery.of(ctx).viewInsets.bottom + 24,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Ubah Foto Profil',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 16),
                ClipOval(
                  child: SizedBox(
                    width: 84,
                    height: 84,
                    child: ctrl.text.trim().isNotEmpty
                        ? SmartImage(url: ctrl.text.trim(), fit: BoxFit.cover)
                        : CircleAvatar(
                            backgroundColor: Theme.of(ctx).colorScheme.primaryContainer,
                            child: Text(
                              user.displayName.isNotEmpty
                                  ? user.displayName[0].toUpperCase()
                                  : 'M',
                              style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w900),
                            ),
                          ),
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: ctrl,
                  keyboardType: TextInputType.url,
                  onChanged: (_) => setModalState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'URL Foto Profil (https://...)',
                    hintText: 'Kosongkan untuk pakai avatar standar',
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: busy
                            ? null
                            : () {
                                ctrl.clear();
                                setModalState(() {});
                              },
                        child: const Text('Reset Standar'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      flex: 2,
                      child: FilledButton(
                        onPressed: busy
                            ? null
                            : () async {
                                final rawAvatar = ctrl.text.trim();
                                if (rawAvatar.isNotEmpty &&
                                    RustCore.instance.validateUrl(AppConfig.resolveUrl(rawAvatar)) == null) {
                                  ScaffoldMessenger.of(ctx).showSnackBar(
                                    const SnackBar(
                                      content: Text('URL foto profil harus memakai HTTPS yang valid.'),
                                    ),
                                  );
                                  return;
                                }
                                setModalState(() => busy = true);
                                try {
                                  await ref.read(apiClientProvider).updateAvatar(rawAvatar);
                                  if (ctx.mounted) Navigator.pop(ctx, true);
                                } catch (e) {
                                  if (!ctx.mounted) return;
                                  setModalState(() => busy = false);
                                  ScaffoldMessenger.of(ctx).showSnackBar(
                                    SnackBar(
                                      content: Text(ref.read(apiClientProvider).extractError(e)),
                                    ),
                                  );
                                }
                              },
                        child: busy
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Text('Simpan PP'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
    ctrl.dispose();
    if (saved == true) {
      ref.invalidate(currentUserProvider);
      ref.invalidate(chatMessagesProvider);
    }
  }

  Future<void> _handleAuth({bool isRegister = false}) async {
    final ok = await showAuthSheet(context, initialRegister: isRegister);
    if (ok == true) {
      ref.invalidate(currentUserProvider);
      final user = await ref.read(currentUserProvider.future);
      if (user != null && _isStaff(user.role) && mounted) {
        _openAdminPopup(user.role);
      }
    }
  }

  void _openSettings() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const SettingsScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final userAsync = ref.watch(currentUserProvider);
    final me = userAsync.value;

    return Scaffold(
      appBar: HeroBar(
        title: const Text('Profil'),
        actions: [
          IconButton(
            tooltip: 'Pengaturan',
            onPressed: _openSettings,
            icon: ModernIcon(ModernIconName.settings, size: 22, color: cs.onSurface),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 110),
        children: [
          userAsync.when(
            loading: () => const Card(
              child: Padding(
                padding: EdgeInsets.all(28),
                child: Center(child: CircularProgressIndicator()),
              ),
            ),
            error: (_, _) => const Card(
              child: Padding(
                padding: EdgeInsets.all(20),
                child: Text('Tidak dapat memuat profil saat ini.'),
              ),
            ),
            data: (user) {
              if (user == null) {
                return Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        cs.primary.withValues(alpha: 0.22),
                        cs.surfaceContainerHigh,
                      ],
                    ),
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: cs.primary.withValues(alpha: 0.25)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          CircleAvatar(
                            radius: 28,
                            backgroundColor: cs.primaryContainer,
                            child: ModernIcon(
                              ModernIconName.profile,
                              size: 28,
                              color: cs.onPrimaryContainer,
                              active: true,
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Selamat Datang!',
                                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Masuk untuk chat, balas pesan, bookmark & Studio.',
                                  style: TextStyle(fontSize: 13, color: cs.onSurfaceVariant),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: FilledButton.icon(
                              onPressed: () => _handleAuth(isRegister: false),
                              icon: const Icon(Icons.login_rounded, size: 18),
                              label: const Text('Masuk'),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: FilledButton.tonalIcon(
                              onPressed: () => _handleAuth(isRegister: true),
                              icon: const Icon(Icons.person_add_alt_1_rounded, size: 18),
                              label: const Text('Daftar'),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              }

              final roleCol = _roleColor(user.role, cs);
              return Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      roleCol.withValues(alpha: 0.2),
                      cs.surfaceContainerHigh,
                    ],
                  ),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: roleCol.withValues(alpha: 0.3)),
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        GestureDetector(
                          onTap: () => _openAvatarEditor(user),
                          child: Stack(
                            children: [
                              if (user.avatar.isNotEmpty)
                                ClipOval(
                                  child: SizedBox(
                                    width: 58,
                                    height: 58,
                                    child: SmartImage(url: user.avatar, fit: BoxFit.cover),
                                  ),
                                )
                              else
                                CircleAvatar(
                                  radius: 29,
                                  backgroundColor: roleCol.withValues(alpha: 0.22),
                                  child: Text(
                                    user.displayName.isNotEmpty
                                        ? user.displayName[0].toUpperCase()
                                        : 'M',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w900,
                                      fontSize: 22,
                                      color: roleCol,
                                    ),
                                  ),
                                ),
                              Positioned(
                                right: 0,
                                bottom: 0,
                                child: Container(
                                  width: 20,
                                  height: 20,
                                  decoration: BoxDecoration(
                                    color: cs.primary,
                                    shape: BoxShape.circle,
                                    border: Border.all(color: cs.surface, width: 2),
                                  ),
                                  child: Icon(Icons.edit_rounded, size: 11, color: cs.onPrimary),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Wrap(
                                crossAxisAlignment: WrapCrossAlignment.center,
                                spacing: 6,
                                runSpacing: 4,
                                children: [
                                  Text(
                                    user.displayName,
                                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
                                  ),
                                  VerifiedCheck(badge: user.verifiedBadge, size: 17),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Row(
                                children: [
                                  Text(
                                    '@${user.username}',
                                    style: TextStyle(
                                      color: cs.onSurfaceVariant,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: roleCol.withValues(alpha: 0.18),
                                      borderRadius: BorderRadius.circular(99),
                                    ),
                                    child: Text(
                                      user.role.toUpperCase(),
                                      style: TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w900,
                                        color: roleCol,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    if (_isStaff(user.role)) ...[
                      FilledButton.icon(
                        style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(46)),
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => AdminPanelScreen(role: user.role),
                          ),
                        ),
                        icon: const Icon(Icons.fact_check_rounded),
                        label: const Text('Review Ajuan & Kapasitas Storage'),
                      ),
                      const SizedBox(height: 8),
                      FilledButton.tonalIcon(
                        style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(44)),
                        onPressed: () => _openAdminPopup(user.role),
                        icon: const Icon(Icons.admin_panel_settings_rounded),
                        label: const Text('Buka Admin Control Center'),
                      ),
                      const SizedBox(height: 10),
                    ],
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(44)),
                      onPressed: () async {
                        await ref.read(apiClientProvider).logout();
                        ref.invalidate(currentUserProvider);
                      },
                      icon: const Icon(Icons.logout_rounded, size: 18),
                      label: const Text('Keluar dari Akun'),
                    ),
                  ],
                ),
              );
            },
          ),
          const SizedBox(height: 20),
          const Padding(
            padding: EdgeInsets.only(left: 4, bottom: 8),
            child: Text(
              'Aktivitas & Menu',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
            ),
          ),
          Card(
            child: Column(
              children: [
                if (me != null && _canUseStudio(me.role)) ...[
                  NiceTile(
                    leading: ModernIcon(ModernIconName.studio, size: 22, color: cs.primary, active: true),
                    title: const Text('Studio Kreator'),
                    subtitle: const Text('Kelola, tambah & edit resource milikmu'),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(builder: (_) => const StudioScreen()),
                    ),
                  ),
                  const Divider(height: 1),
                ],
                NiceTile(
                  leading: ModernIcon(ModernIconName.bookmark, size: 22, color: cs.primary),
                  title: const Text('Bookmark Tersimpan'),
                  subtitle: const Text('Daftar addon & resource favoritmu'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () {
                    if (me == null) {
                      _handleAuth();
                      return;
                    }
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(builder: (_) => const BookmarksScreen()),
                    );
                  },
                ),
                const Divider(height: 1),
                NiceTile(
                  leading: ModernIcon(ModernIconName.settings, size: 22, color: cs.primary),
                  title: const Text('Pengaturan'),
                  subtitle: const Text('Tema tampilan, cek update & tentang aplikasi'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: _openSettings,
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          const Padding(
            padding: EdgeInsets.only(left: 4, bottom: 8),
            child: Text(
              'Lainnya',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
            ),
          ),
          Card(
            child: Column(
              children: [
                NiceTile(
                  leading: ModernIcon(ModernIconName.web, size: 22, color: cs.primary),
                  title: const Text('Buka Website Mcid Hub'),
                  subtitle: const Text('hub.mcid.web.id'),
                  trailing: const Icon(Icons.open_in_new_rounded, size: 18),
                  onTap: () => launchUrl(
                    Uri.parse(AppConfig.apiBaseUrl),
                    mode: LaunchMode.externalApplication,
                  ),
                ),
                const Divider(height: 1),
                NiceTile(
                  leading: ModernIcon(ModernIconName.share, size: 22, color: cs.primary),
                  title: const Text('Bagikan Aplikasi'),
                  subtitle: const Text('Ajak teman pakai Mcid Hub'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => SharePlus.instance.share(
                    ShareParams(
                      text:
                          'Download addon, map, texture pack & skin Minecraft gratis di Mcid Hub: ${AppConfig.apiBaseUrl}/download',
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
