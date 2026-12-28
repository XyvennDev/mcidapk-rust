import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../core/config.dart';
import '../models/models.dart';
import '../state/providers.dart';
import '../widgets/item_card.dart';
import '../widgets/skeletons.dart';
import 'item_detail_screen.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key, required this.onOpenExplore});
  final VoidCallback onOpenExplore;

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  String _selectedCategory = 'Semua';
  int _heroIdx = 0;
  late final PageController _pageCtrl = PageController(viewportFraction: 0.9);

  @override
  void dispose() {
    _pageCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final itemsAsync = ref.watch(itemsProvider);

    final isDark = Theme.of(context).brightness == Brightness.dark;

    Widget title(String text) => Padding(
          padding: const EdgeInsets.only(top: 26, bottom: 14),
          child: Row(
            children: [
              Container(
                width: 5,
                height: 22,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [cs.primary, cs.secondary],
                  ),
                  borderRadius: BorderRadius.circular(9),
                ),
              ),
              const SizedBox(width: 10),
              Text(text, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900, letterSpacing: -0.4)),
            ],
          ),
        );

    Widget glow(Widget child) => DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            boxShadow: [
              BoxShadow(
                color: cs.secondary.withValues(alpha: isDark ? 0.35 : 0.14),
                blurRadius: 26,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: child,
        );

    return Scaffold(
      body: DecoratedBox(
        decoration: BoxDecoration(
          gradient: RadialGradient(
            center: Alignment.topRight,
            radius: 1.2,
            colors: [cs.secondary.withValues(alpha: isDark ? 0.28 : 0.12), cs.surface.withValues(alpha: 0)],
          ),
        ),
        child: SafeArea(
          bottom: false,
          child: RefreshIndicator(
            onRefresh: () async => ref.invalidate(itemsProvider),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(18, 14, 18, 120),
              children: [
                Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: Image.asset('assets/images/logo.png', width: 46, height: 46),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Mcid Hub',
                              style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900, letterSpacing: -1)),
                          Text('Hub Download Minecraft Indonesia',
                              style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant)),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Material(
                  color: cs.onSurface.withValues(alpha: 0.06),
                  shape: StadiumBorder(side: BorderSide(color: cs.primary.withValues(alpha: 0.35))),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: widget.onOpenExplore,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                      child: Row(
                        children: [
                          Icon(Icons.search_rounded, color: cs.primary),
                          const SizedBox(width: 10),
                          Text('Cari addon, map, skin…', style: TextStyle(color: cs.onSurfaceVariant)),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  height: 42,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: AppConfig.categories.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 8),
                    itemBuilder: (_, i) {
                      final cat = AppConfig.categories[i];
                      return ChoiceChip(
                        label: Text(cat),
                        selected: _selectedCategory == cat,
                        onSelected: (_) => setState(() {
                          _selectedCategory = cat;
                          _heroIdx = 0;
                          if (_pageCtrl.hasClients) _pageCtrl.jumpToPage(0);
                        }),
                      );
                    },
                  ),
                ),
                itemsAsync.when(
                  loading: () => const Padding(padding: EdgeInsets.only(top: 20), child: HomeSkeleton()),
                  error: (e, _) => Padding(
                    padding: const EdgeInsets.only(top: 40),
                    child: Column(
                      children: [
                        Icon(Icons.cloud_off_rounded, size: 44, color: cs.error),
                        const SizedBox(height: 10),
                        Text(ref.read(apiClientProvider).extractError(e), textAlign: TextAlign.center),
                      ],
                    ),
                  ),
                  data: (items) {
                    final filtered = _selectedCategory == 'Semua'
                        ? items
                        : items.where((it) => it.kategori == _selectedCategory).toList();
                    if (filtered.isEmpty) {
                      return const Padding(
                        padding: EdgeInsets.only(top: 60),
                        child: Center(child: Text('Belum ada item di kategori ini.')),
                      );
                    }
                    final spotlight = filtered.where((it) => it.featured).toList();
                    final heroList = spotlight.isNotEmpty ? spotlight : filtered.take(5).toList();
                    final popular = [...filtered]..sort((a, b) => b.downloads.compareTo(a.downloads));

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        title('Unggulan'),
                        SizedBox(
                          height: 250,
                          child: PageView.builder(
                            controller: _pageCtrl,
                            clipBehavior: Clip.none,
                            onPageChanged: (i) => setState(() => _heroIdx = i),
                            itemCount: heroList.length,
                            itemBuilder: (_, i) => AnimatedScale(
                              scale: _heroIdx == i ? 1 : 0.92,
                              duration: const Duration(milliseconds: 260),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 4),
                                child: glow(ItemCard(item: heroList[i], onTap: () => _openDetail(heroList[i]))),
                              ),
                            ),
                          ),
                        ),
                        title('Top 3'),
                        SizedBox(
                          height: 170,
                          child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            clipBehavior: Clip.none,
                            itemCount: popular.take(3).length,
                            separatorBuilder: (_, _) => const SizedBox(width: 14),
                            itemBuilder: (_, i) => SizedBox(
                              width: 210,
                              child: Stack(
                                fit: StackFit.expand,
                                children: [
                                  glow(ItemCard(item: popular[i], onTap: () => _openDetail(popular[i]))),
                                  Positioned(
                                    top: 4,
                                    left: 12,
                                    child: IgnorePointer(
                                      child: Text(
                                        '${i + 1}',
                                        style: TextStyle(
                                          fontSize: 46,
                                          fontWeight: FontWeight.w900,
                                          color: cs.primary,
                                          shadows: const [Shadow(color: Colors.black, blurRadius: 12)],
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        if (popular.length > 3) title('Populer lainnya'),
                        for (final it in popular.skip(3).take(17))
                          Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: ItemCard(item: it, compact: true, onTap: () => _openDetail(it)),
                          ),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _openDetail(McidItem item) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => ItemDetailScreen(item: item)),
    );
  }
}
