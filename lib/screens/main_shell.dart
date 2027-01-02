import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../models/models.dart';
import '../state/providers.dart';
import '../state/update_provider.dart';
import '../widgets/announcement_popup.dart';
import '../widgets/modern_icons.dart';
import '../widgets/offline_state.dart';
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
  Timer? _maintTickTimer;
  int _nowMs = DateTime.now().millisecondsSinceEpoch;
  bool _popupChecked = false;
  bool _autoRefreshedEnd = false;

  @override
  void dispose() {
    _chatTimer?.cancel();
    _maintTickTimer?.cancel();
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
    _maintTickTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      final maint = ref.read(maintenanceProvider).value;
      if (maint != null && (maint.blocksAndroidApk || maint.scheduled) && (maint.hasEndTime || maint.hasStartTime)) {
        final now = DateTime.now().millisecondsSinceEpoch;
        if (mounted) setState(() => _nowMs = now);
        if (maint.active && maint.endAt > 0 && now >= maint.endAt && !_autoRefreshedEnd) {
          _autoRefreshedEnd = true;
          ref.invalidate(maintenanceProvider);
          ref.invalidate(itemsProvider);
        }
      }
    });
    Future.microtask(() {
      ref.invalidate(currentUserProvider);
      _checkStartupUpdate();
      _checkStartupPopup();
    });
  }

  Future<void> _checkStartupPopup() async {
    if (_popupChecked) return;
    _popupChecked = true;
    try {
      final maint = await ref.read(maintenanceProvider.future);
      if (maint.blocksAndroidApk) return;
      final popups = await ref.read(popupsProvider.future);
      if (!mounted || popups.isEmpty) return;
      await maybeShowAnnouncementPopup(
        context,
        popups: popups,
        store: ref.read(secureStoreProvider),
      );
    } catch (_) {
      // Silent on background popup check
    }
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

  Widget _buildMaintenanceScreen(ColorScheme cs, MaintenanceInfo maint) {
    final remaining = maint.formatRemaining(_nowMs);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    color: cs.primaryContainer,
                    borderRadius: BorderRadius.circular(26),
                  ),
                  child: Icon(Icons.build_rounded, size: 42, color: cs.onPrimaryContainer),
                ),
                const SizedBox(height: 16),
                Text(
                  maint.title,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 8),
                Text(
                  maint.message,
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 13.5, height: 1.45, color: cs.onSurfaceVariant),
                ),
                if (remaining.isNotEmpty) ...[
                  const SizedBox(height: 18),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                    decoration: BoxDecoration(
                      color: cs.surfaceContainerHigh,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: cs.outlineVariant.withValues(alpha: 0.3)),
                    ),
                    child: Column(
                      children: [
                        Text(
                          'Estimasi Selesai',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: cs.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          remaining,
                          style: TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.w900,
                            color: cs.primary,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                if (maint.hasStartTime || maint.hasEndTime) ...[
                  const SizedBox(height: 12),
                  if (maint.hasStartTime)
                    Text(
                      'Mulai: ${formatWibDate(maint.startAt)} • ${formatWibTime(maint.startAt)}',
                      style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant),
                    ),
                  if (maint.hasEndTime)
                    Text(
                      'Selesai: ${formatWibDate(maint.endAt)} • ${formatWibTime(maint.endAt)}',
                      style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant),
                    ),
                ],
                const SizedBox(height: 22),
                FilledButton.icon(
                  onPressed: () {
                    _autoRefreshedEnd = false;
                    ref.invalidate(maintenanceProvider);
                    ref.invalidate(itemsProvider);
                  },
                  icon: const Icon(Icons.refresh_rounded),
                  label: const Text('Cek Lagi'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final upd = ref.watch(updateDownloadProvider);
    final maint = ref.watch(maintenanceProvider).value;
    final me = ref.watch(currentUserProvider).value;
    final itemsAsync = ref.watch(itemsProvider);
    final isAdminOrCo = me != null &&
        (me.role.toLowerCase() == 'admin' || me.role.toLowerCase() == 'coadmin');
    if (maint != null && maint.blocksAndroidApk && !isAdminOrCo) {
      return _buildMaintenanceScreen(cs, maint);
    }

    final isOfflineTop = itemsAsync.hasError &&
        ref.read(apiClientProvider).isOfflineError(itemsAsync.error!);
    final showMiniBar = upd.info != null && (upd.busy || upd.hasCachedFile);
    final bottomInset = MediaQuery.of(context).padding.bottom;

    return Scaffold(
      extendBody: true,
      body: Stack(
        children: [
          IndexedStack(index: _index, children: _pages),
          if (isOfflineTop)
            Positioned(
              left: 0,
              right: 0,
              top: MediaQuery.of(context).padding.top + 4,
              child: OfflineStateView(
                compact: true,
                isOffline: true,
                onRetry: () {
                  ref.invalidate(itemsProvider);
                  ref.invalidate(maintenanceProvider);
                  ref.invalidate(currentUserProvider);
                },
              ),
            ),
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
        child: Container(
          height: 72,
          decoration: BoxDecoration(
            color: cs.surfaceContainerHigh,
            borderRadius: BorderRadius.circular(26),
            boxShadow: const [BoxShadow(color: Color(0x40000000), blurRadius: 24, offset: Offset(0, 8))],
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
        ),
      ),
    );
  }
}
