import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../core/config.dart';
import '../models/models.dart';
import '../state/providers.dart';
import '../widgets/item_card.dart';
import 'item_detail_screen.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key, required this.onOpenExplore});
  final VoidCallback onOpenExplore;

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  String _selectedCategory = 'Semua';
  late final PageController _pageCtrl = PageController(viewportFraction: 0.92);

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
              Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: Image.asset('assets/images/logo.png', width: 42, height: 42),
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
                          'Temukan addon & resource terbaru',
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
              ),
              const SizedBox(height: 16),
              SizedBox(
                height: 38,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: AppConfig.categories.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 8),
                  itemBuilder: (_, i) {
                    final cat = AppConfig.categories[i];
                    final selected = _selectedCategory == cat;
                    return ChoiceChip(
                      label: Text(cat),
                      selected: selected,
                      onSelected: (_) => setState(() => _selectedCategory = cat),
                    );
                  },
                ),
              ),
              const SizedBox(height: 20),
              itemsAsync.when(
                loading: () => const Padding(
                  padding: EdgeInsets.symmetric(vertical: 48),
                  child: Center(child: CircularProgressIndicator()),
                ),
                error: (e, _) => Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      children: [
                        Icon(Icons.cloud_off_rounded, size: 36, color: cs.error),
                        const SizedBox(height: 8),
                        const Text('Gagal memuat katalog. Tarik ke bawah untuk coba lagi.'),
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
                          height: 220,
                          child: PageView.builder(
                            controller: _pageCtrl,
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
                        const SizedBox(height: 22),
                      ],
                      const Text(
                        'Terpopuler',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
                      ),
                      const SizedBox(height: 12),
                      ...popular.take(15).map(
                            (it) => Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: ItemCard(
                                item: it,
                                compact: true,
                                onTap: () => _openDetail(it),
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
