import 'dart:ui' show ImageFilter;
import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../state/providers.dart';
import '../state/update_provider.dart';
import '../widgets/modern_icons.dart';
import '../widgets/update_sheet.dart';
import 'community_screen.dart';
import 'explore_screen.dart';
import 'home_screen.dart';
import 'profile_screen.dart';

class MainShell extends ConsumerStatefulWidget {
  const MainShell({super.key});

  @override
  ConsumerState<MainShell> createState() => _MainShellState();
}

class _MainShellState extends ConsumerState<MainShell> {
  int _index = 0;
  Timer? _chatTimer;

  @override
  void dispose() {
    _chatTimer?.cancel();
    super.dispose();
  }

  late final List<Widget> _pages = [
    HomeScreen(onOpenExplore: () => _selectTab(1)),
    const ExploreScreen(),
    const CommunityScreen(),
    const ProfileScreen(),
  ];

  static const _navItems = [
    (ModernIconName.home, 'Beranda'),
    (ModernIconName.explore, 'Jelajah'),
    (ModernIconName.chat, 'Komunitas'),
    (ModernIconName.profile, 'Profil'),
  ];

  @override
  void initState() {
    super.initState();
    _chatTimer = Timer.periodic(const Duration(seconds: 10), (_) {
      if (_index == 2) ref.invalidate(chatMessagesProvider);
    });
    Future.microtask(() {
      ref.invalidate(currentUserProvider);
      _checkStartupUpdate();
    });
  }

  Future<void> _checkStartupUpdate() async {
    try {
      final info = await ref.read(updaterServiceProvider).checkForUpdate();
      if (info == null || !mounted) return;
      await ref.read(updaterServiceProvider).requestNotificationPermission();
      if (!mounted) return;
      ref.read(updateDownloadProvider.notifier).registerAvailable(info);
      await showUpdateDialog(context, info);
    } catch (_) {
      // Silent on background startup check
    }
  }

  void _selectTab(int i) {
    HapticFeedback.selectionClick();
    setState(() => _index = i);
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final upd = ref.watch(updateDownloadProvider);
    final maint = ref.watch(maintenanceProvider).value;
    final me = ref.watch(currentUserProvider).value;
    final isAdminOrCo = me != null &&
        (me.role.toLowerCase() == 'admin' || me.role.toLowerCase() == 'coadmin');
    if (maint != null && maint.blocksAndroidApk && !isAdminOrCo) {
      return Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.build_rounded, size: 54, color: cs.primary),
                const SizedBox(height: 14),
                Text(
                  maint.title,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 8),
                Text(
                  maint.message,
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 13.5, color: cs.onSurfaceVariant),
                ),
                const SizedBox(height: 20),
                FilledButton.icon(
                  onPressed: () {
                    ref.invalidate(maintenanceProvider);
                    ref.invalidate(itemsProvider);
                  },
                  icon: const Icon(Icons.refresh_rounded),
                  label: const Text('Coba Lagi'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final showMiniBar = upd.info != null && (upd.busy || upd.hasCachedFile);
    final bottomInset = MediaQuery.of(context).padding.bottom;

    return Scaffold(
      extendBody: true,
      body: Stack(
        children: [
          IndexedStack(index: _index, children: _pages),
          if (showMiniBar)
            Positioned(
              left: 16,
              right: 16,
              bottom: 92 + bottomInset,
              child: Material(
                elevation: 6,
                borderRadius: BorderRadius.circular(18),
                color: cs.primaryContainer,
                child: InkWell(
                  borderRadius: BorderRadius.circular(18),
                  onTap: () => showUpdateDialog(context, upd.info!),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    child: Row(
                      children: [
                        ModernIcon(
                          ModernIconName.update,
                          size: 20,
                          color: cs.onPrimaryContainer,
                          active: true,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                upd.busy
                                    ? 'Mengunduh v${upd.info!.version} • ${(upd.progress * 100).round()}%'
                                    : 'v${upd.info!.version} siap dipasang',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w800,
                                  color: cs.onPrimaryContainer,
                                ),
                              ),
                              if (upd.busy) ...[
                                const SizedBox(height: 5),
                                LinearProgressIndicator(
                                  value: upd.progress > 0 ? upd.progress : null,
                                  minHeight: 4,
                                  borderRadius: BorderRadius.circular(99),
                                ),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          upd.busy ? 'Lihat' : 'Pasang',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w900,
                            color: cs.onPrimaryContainer,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.fromLTRB(12, 0, 12, 10),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(28),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
            child: Container(
          height: 72,
          decoration: BoxDecoration(
            color: cs.surfaceContainerHigh.withValues(alpha: 0.62),
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: cs.primary.withValues(alpha: 0.28)),
          ),
          child: Row(
            children: List.generate(_navItems.length, (i) {
              final active = i == _index;
              final item = _navItems[i];
              final color = active ? cs.primary : cs.onSurfaceVariant;
              return Expanded(
                child: InkResponse(
                  onTap: () => _selectTab(i),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 250),
                        curve: Curves.easeOutCubic,
                        width: active ? 56 : 36,
                        height: 32,
                        decoration: BoxDecoration(
                          color: active ? cs.primaryContainer : Colors.transparent,
                          borderRadius: BorderRadius.circular(99),
                        ),
                        child: Center(child: ModernIcon(item.$1, size: 22, color: color, active: active)),
                      ),
                      const SizedBox(height: 3),
                      Text(item.$2, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: color)),
                    ],
                  ),
                ),
              );
            }),
          ),
        ))),
      ),
    );
  }
}
