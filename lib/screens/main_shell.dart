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
    Future.microtask(() {
      ref.invalidate(currentUserProvider);
      _checkStartupUpdate();
    });
  }

  Future<void> _checkStartupUpdate() async {
    try {
      final info = await ref.read(updaterServiceProvider).checkForUpdate();
      if (info == null || !mounted) return;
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
        minimum: const EdgeInsets.fromLTRB(16, 0, 16, 12),
        child: Container(
          height: 68,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            color: cs.surfaceContainer.withValues(alpha: 0.96),
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: cs.outlineVariant.withValues(alpha: 0.28)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.22),
                blurRadius: 20,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: List.generate(_navItems.length, (i) {
              final active = i == _index;
              final item = _navItems[i];
              return GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => _selectTab(i),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeOutCubic,
                  padding: EdgeInsets.symmetric(horizontal: active ? 16 : 12, vertical: 10),
                  decoration: BoxDecoration(
                    color: active ? cs.primary.withValues(alpha: 0.16) : Colors.transparent,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      ModernIcon(
                        item.$1,
                        size: 21,
                        color: active ? cs.primary : cs.onSurfaceVariant,
                        active: active,
                      ),
                      if (active) ...[
                        const SizedBox(width: 7),
                        Text(
                          item.$2,
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
                            color: cs.primary,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}
