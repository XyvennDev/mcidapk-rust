import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../core/config.dart';
import '../core/rust_bridge.dart';
import '../models/models.dart';
import '../state/providers.dart';
import '../widgets/item_card.dart';
import '../widgets/offline_state.dart';
import '../widgets/skeletons.dart';
import 'item_detail_screen.dart';

class ExploreScreen extends ConsumerStatefulWidget {
  const ExploreScreen({super.key});

  @override
  ConsumerState<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends ConsumerState<ExploreScreen> {
  final _controller = TextEditingController();
  String _query = '';
  String _category = 'Semua';
  bool _grid = true;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final itemsAsync = ref.watch(itemsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Jelajah'),
        actions: [
          IconButton(
            onPressed: () => setState(() => _grid = !_grid),
            icon: Icon(_grid ? Icons.view_list_rounded : Icons.grid_view_rounded),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
            child: TextField(
              controller: _controller,
              onChanged: (v) => setState(() => _query = v),
              decoration: InputDecoration(
                hintText: 'Cari addon, map, shader... (Rust search)',
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: _query.isNotEmpty
                    ? IconButton(
                        onPressed: () {
                          _controller.clear();
                          setState(() => _query = '');
                        },
                        icon: const Icon(Icons.close_rounded),
                      )
                    : null,
              ),
            ),
          ),
          Builder(
            builder: (_) {
              final allItems = itemsAsync.value ?? const <McidItem>[];
              final counts = <String, int>{};
              for (final it in allItems) {
                final key = it.kategori.trim().toLowerCase();
                counts[key] = (counts[key] ?? 0) + 1;
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    height: 38,
                    child: ListView.separated(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      scrollDirection: Axis.horizontal,
                      itemCount: AppConfig.categories.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 8),
                      itemBuilder: (_, i) {
                        final cat = AppConfig.categories[i];
                        final cnt = cat == 'Semua'
                            ? allItems.length
                            : (counts[cat.toLowerCase()] ?? 0);
                        return FilterChip(
                          label: Text(allItems.isEmpty ? cat : '$cat ($cnt)'),
                          selected: _category == cat,
                          onSelected: (_) => setState(() => _category = cat),
                        );
                      },
                    ),
                  ),
                  if (allItems.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                      child: Text(
                        'Total ${allItems.length} resource tayang',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: cs.onSurfaceVariant,
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
          const SizedBox(height: 10),
          Expanded(
            child: itemsAsync.when(
              loading: () => _grid ? const ExploreGridSkeleton() : const ListSkeleton(height: 88),
              error: (e, _) => OfflineStateView(
                isOffline: ref.read(apiClientProvider).isOfflineError(e),
                message: ref.read(apiClientProvider).extractError(e),
                onRetry: () => ref.invalidate(itemsProvider),
              ),
              data: (items) {
                final byId = {for (final it in items) it.id: it};
                final rankedIds = RustCore.instance.rankItemIds(
                  items.map((e) => <String, dynamic>{
                    'id': e.id, 'judul': e.judul, 'kategori': e.kategori, 'desk': e.desk,
                    'downloads': e.downloads < 0 ? 0 : e.downloads,
                    'featured': e.featured, 'tags': e.tags,
                  }).toList(),
                  _query,
                  _category,
                );
                final results = rankedIds.map((id) => byId[id]).whereType<McidItem>().toList();

                if (results.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.search_off_rounded, size: 44, color: cs.onSurfaceVariant),
                        const SizedBox(height: 8),
                        const Text('Tidak ada item yang cocok.'),
                      ],
                    ),
                  );
                }

                if (_grid) {
                  return GridView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 110),
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      mainAxisSpacing: 12,
                      crossAxisSpacing: 12,
                      childAspectRatio: 0.74,
                    ),
                    itemCount: results.length,
                    itemBuilder: (_, i) {
                      final it = results[i];
                      return ItemCard(
                        item: it,
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => ItemDetailScreen(item: it),
                          ),
                        ),
                      );
                    },
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 110),
                  itemCount: results.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (_, i) {
                    final it = results[i];
                    return ItemCard(
                      item: it,
                      compact: true,
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => ItemDetailScreen(item: it),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
