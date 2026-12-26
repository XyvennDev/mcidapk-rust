import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../core/rust_bridge.dart';
import '../state/providers.dart';
import '../widgets/admin_popup.dart';
import '../widgets/update_sheet.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  String _version = '-';
  bool _checkingUpdate = false;

  @override
  void initState() {
    super.initState();
    _loadVersion();
  }

  Future<void> _loadVersion() async {
    final v = await ref.read(updaterServiceProvider).currentVersion();
    if (mounted) setState(() => _version = v);
  }

  bool _isStaff(String role) =>
      role == 'admin' || role == 'coadmin' || role == 'moderator';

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

  Future<void> _checkUpdate() async {
    setState(() => _checkingUpdate = true);
    try {
      final info = await ref.read(updaterServiceProvider).checkForUpdate();
      if (!mounted) return;
      if (info == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Aplikasi sudah versi terbaru.')),
        );
      } else {
        showModalBottomSheet<void>(
          context: context,
          isScrollControlled: true,
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          ),
          builder: (_) => UpdateSheet(info: info),
        );
      }
    } catch (e) {
      if (!mounted) return;
      final msg = ref.read(apiClientProvider).extractError(
            e,
            fallback: 'Gagal mengecek update saat ini.',
          );
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
    } finally {
      if (mounted) setState(() => _checkingUpdate = false);
    }
  }

  Future<void> _openAuthModal() async {
    final userCtrl = TextEditingController();
    final passCtrl = TextEditingController();
    final nameCtrl = TextEditingController();
    bool isRegister = false;
    bool busy = false;
    String? errorMsg;

    final ok = await showModalBottomSheet<bool>(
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
              Row(
                children: [
                  Expanded(
                    child: Text(
                      isRegister ? 'Daftar Akun Baru' : 'Masuk ke Mcid Hub',
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
                    ),
                  ),
                  TextButton(
                    onPressed: busy
                        ? null
                        : () => setModalState(() {
                              isRegister = !isRegister;
                              errorMsg = null;
                            }),
                    child: Text(isRegister ? 'Sudah punya akun?' : 'Daftar'),
                  ),
                ],
              ),
              if (errorMsg != null) ...[
                const SizedBox(height: 8),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Theme.of(ctx).colorScheme.errorContainer,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Text(
                    errorMsg!,
                    style: TextStyle(
                      color: Theme.of(ctx).colorScheme.onErrorContainer,
                      fontSize: 13,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 12),
              if (isRegister) ...[
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(hintText: 'Nama panggilan'),
                ),
                const SizedBox(height: 10),
              ],
              TextField(
                controller: userCtrl,
                decoration: const InputDecoration(hintText: 'Username'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: passCtrl,
                obscureText: true,
                decoration: const InputDecoration(hintText: 'Password'),
              ),
              const SizedBox(height: 16),
              FilledButton(
                style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(50)),
                onPressed: busy
                    ? null
                    : () async {
                        setModalState(() {
                          busy = true;
                          errorMsg = null;
                        });
                        try {
                          final api = ref.read(apiClientProvider);
                          if (isRegister) {
                            await api.register(userCtrl.text, passCtrl.text, nameCtrl.text);
                          } else {
                            await api.login(userCtrl.text, passCtrl.text);
                          }
                          if (ctx.mounted) Navigator.of(ctx).pop(true);
                        } catch (e) {
                          setModalState(() {
                            busy = false;
                            errorMsg = ref.read(apiClientProvider).extractError(e);
                          });
                        }
                      },
                child: busy
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text(isRegister ? 'Daftar Sekarang' : 'Masuk'),
              ),
            ],
          ),
        ),
      ),
    );
    userCtrl.dispose();
    passCtrl.dispose();
    nameCtrl.dispose();
    if (ok == true) {
      ref.invalidate(currentUserProvider);
      final user = await ref.read(currentUserProvider.future);
      if (user != null && _isStaff(user.role) && mounted) {
        _openAdminPopup(user.role);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final userAsync = ref.watch(currentUserProvider);
    final mode = ref.watch(themeModeProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Profil & Pengaturan')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 110),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: userAsync.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (_, _) => const Text('Tidak dapat memuat profil.'),
                data: (user) {
                  if (user == null) {
                    return Row(
                      children: [
                        CircleAvatar(
                          radius: 26,
                          backgroundColor: cs.primaryContainer,
                          child: Icon(Icons.person_rounded, color: cs.onPrimaryContainer),
                        ),
                        const SizedBox(width: 14),
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Belum Masuk',
                                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                              Text('Masuk untuk chat & upvote request.'),
                            ],
                          ),
                        ),
                        FilledButton(onPressed: _openAuthModal, child: const Text('Masuk')),
                      ],
                    );
                  }
                  return Column(
                    children: [
                      Row(
                        children: [
                          CircleAvatar(
                            radius: 26,
                            backgroundColor: cs.primaryContainer,
                            child: Text(
                              user.username.isNotEmpty ? user.username[0].toUpperCase() : 'M',
                              style: const TextStyle(fontWeight: FontWeight.w900),
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(user.displayName,
                                    style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                                Text('@${user.username} • ${user.role.toUpperCase()}',
                                    style: TextStyle(color: cs.primary, fontWeight: FontWeight.w700)),
                              ],
                            ),
                          ),
                          TextButton(
                            onPressed: () async {
                              await ref.read(apiClientProvider).logout();
                              ref.invalidate(currentUserProvider);
                            },
                            child: const Text('Keluar'),
                          ),
                        ],
                      ),
                      if (_isStaff(user.role)) ...[
                        const SizedBox(height: 12),
                        FilledButton.tonalIcon(
                          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(44)),
                          onPressed: () => _openAdminPopup(user.role),
                          icon: const Icon(Icons.admin_panel_settings_rounded),
                          label: const Text('Buka Admin Control Center'),
                        ),
                      ],
                    ],
                  );
                },
              ),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Tema Tampilan',
                      style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                  const SizedBox(height: 12),
                  SegmentedButton<ThemeMode>(
                    segments: const [
                      ButtonSegment(
                        value: ThemeMode.system,
                        label: Text('Sistem'),
                        icon: Icon(Icons.brightness_auto_rounded),
                      ),
                      ButtonSegment(
                        value: ThemeMode.light,
                        label: Text('Terang'),
                        icon: Icon(Icons.light_mode_rounded),
                      ),
                      ButtonSegment(
                        value: ThemeMode.dark,
                        label: Text('Gelap'),
                        icon: Icon(Icons.dark_mode_rounded),
                      ),
                    ],
                    selected: {mode},
                    onSelectionChanged: (s) =>
                        ref.read(themeModeProvider.notifier).setMode(s.first),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: Icon(Icons.memory_rounded, color: cs.primary),
                  title: const Text('Rust Native Core'),
                  subtitle: Text(
                    RustCore.instance.isAvailable
                        ? 'Aktif (${RustCore.instance.coreVersion()})'
                        : 'Fallback Dart aktif',
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: Icon(Icons.system_update_rounded, color: cs.primary),
                  title: Text('Versi v$_version'),
                  subtitle: const Text('Cek update otomatis langsung di APK'),
                  trailing: _checkingUpdate
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : FilledButton.tonal(
                          onPressed: _checkUpdate,
                          child: const Text('Cek Update'),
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
