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

    return Scaffold(
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async => ref.invalidate(itemsProvider),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 110),
            children: [
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [cs.primaryContainer, cs.tertiaryContainer],
                  ),
                  borderRadius: BorderRadius.circular(28),
                ),
                child: Row(
                children: [
                  Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      boxShadow: [
                        BoxShadow(
                          color: cs.primary.withValues(alpha: 0.35),
                          blurRadius: 14,
                        ),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: Image.asset('assets/images/logo.png', width: 42, height: 42),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Mcid Hub',
                          style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900),
                        ),
                        Text(
                          'Hub Download Minecraft Indonesia',
                          style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant),
                        ),
                      ],
                    ),
                  ),
                  IconButton.filledTonal(
                    onPressed: widget.onOpenExplore,
                    icon: const Icon(Icons.search_rounded),
                  ),
                ],
              )),
              const SizedBox(height: 16),
              SizedBox(
                height: 38,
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
                      }),
                    );
                  },
                ),
              ),
              const SizedBox(height: 18),
              itemsAsync.when(
                loading: () => const HomeSkeleton(),
                error: (e, _) => Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      children: [
                        Icon(Icons.cloud_off_rounded, size: 36, color: cs.error),
                        const SizedBox(height: 8),
                        Text(
                          ref.read(apiClientProvider).extractError(e),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                ),
                data: (items) {
                  final filtered = _selectedCategory == 'Semua'
                      ? items
                      : items.where((it) => it.kategori == _selectedCategory).toList();
                  final spotlight = filtered.where((it) => it.featured).toList();
                  final heroList = spotlight.isNotEmpty ? spotlight : filtered.take(5).toList();
                  final popular = [...filtered]
                    ..sort((a, b) => b.downloads.compareTo(a.downloads));

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (heroList.isNotEmpty) ...[
                        SizedBox(
                          height: 232,
                          child: PageView.builder(
                            controller: _pageCtrl,
                            onPageChanged: (i) => setState(() => _heroIdx = i),
                            itemCount: heroList.length,
                            itemBuilder: (_, i) => Padding(
                              padding: const EdgeInsets.only(right: 10),
                              child: ItemCard(
                                item: heroList[i],
                                onTap: () => _openDetail(heroList[i]),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: List.generate(
                            heroList.length,
                            (i) => AnimatedContainer(
                              duration: const Duration(milliseconds: 220),
                              margin: const EdgeInsets.symmetric(horizontal: 3),
                              width: _heroIdx == i ? 20 : 6,
                              height: 6,
                              decoration: BoxDecoration(
                                color: _heroIdx == i ? cs.primary : cs.outlineVariant,
                                borderRadius: BorderRadius.circular(99),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 20),
                      ],
                      const Text(
                        'Terpopuler',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
                      ),
                      const SizedBox(height: 12),
                      ...popular.take(20).toList().asMap().entries.map(
                            (entry) => Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: ItemCard(
                                item: entry.value,
                                compact: true,
                                rank: entry.key + 1,
                                onTap: () => _openDetail(entry.value),
                              ),
                            ),
                          ),
                    ],
                  );
                },
              ),
            ],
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
