import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';

import '../models/models.dart';

class ItemCard extends StatelessWidget {
  const ItemCard({super.key, required this.item, required this.onTap, this.compact = false});

  final McidItem item;
  final VoidCallback onTap;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    if (compact) {
      return Card(
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: SizedBox(
                    width: 84,
                    height: 64,
                    child: _thumb(cs),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.judul,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${item.kategori} • ${item.authorName}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Icon(Icons.download_rounded, size: 14, color: cs.primary),
                          const SizedBox(width: 4),
                          Text('${item.downloads}', style: const TextStyle(fontSize: 12)),
                          const SizedBox(width: 10),
                          if (item.ratingCount > 0) ...[
                            Icon(Icons.star_rounded, size: 14, color: Colors.amber.shade500),
                            const SizedBox(width: 2),
                            Text(item.ratingAvg.toStringAsFixed(1),
                                style: const TextStyle(fontSize: 12)),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AspectRatio(
              aspectRatio: 16 / 9,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  _thumb(cs),
                  Positioned(
                    top: 8,
                    left: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.65),
                        borderRadius: BorderRadius.circular(99),
                      ),
                      child: Text(
                        item.kategori,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.judul,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Icon(Icons.download_rounded, size: 14, color: cs.primary),
                      const SizedBox(width: 4),
                      Text('${item.downloads}', style: const TextStyle(fontSize: 12)),
                      const Spacer(),
                      if (item.safeVerified)
                        Icon(Icons.verified_rounded, size: 15, color: cs.primary),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _thumb(ColorScheme cs) {
    if (item.gambar.isEmpty) {
      return Container(
        color: cs.primaryContainer.withValues(alpha: 0.35),
        child: Icon(Icons.extension_rounded, color: cs.primary, size: 32),
      );
    }
    return CachedNetworkImage(
      imageUrl: item.gambar,
      fit: BoxFit.cover,
      placeholder: (context, url) => Container(
        color: cs.surfaceContainerHighest.withValues(alpha: 0.5),
      ),
      errorWidget: (context, url, err) => Container(
        color: cs.primaryContainer.withValues(alpha: 0.3),
        child: Icon(Icons.image_not_supported_rounded, color: cs.onSurfaceVariant),
      ),
    );
  }
}
