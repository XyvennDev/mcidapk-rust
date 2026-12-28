import 'package:material_ui/material_ui.dart';

import '../models/models.dart';
import 'smart_image.dart';

class ItemCard extends StatelessWidget {
  const ItemCard({
    super.key,
    required this.item,
    required this.onTap,
    this.compact = false,
    this.rank,
  });

  final McidItem item;
  final VoidCallback onTap;
  final bool compact;
  final int? rank;

  Color _rankColor(int r, ColorScheme cs) {
    if (r == 1) return const Color(0xFFF59E0B);
    if (r == 2) return const Color(0xFF94A3B8);
    if (r == 3) return const Color(0xFFD97706);
    return cs.primary;
  }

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
                Stack(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: SizedBox(
                        width: 92,
                        height: 68,
                        child: SmartImage(url: item.gambar, category: item.kategori),
                      ),
                    ),
                    if (rank != null && rank! <= 3)
                      Positioned(
                        top: 4,
                        left: 4,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: _rankColor(rank!, cs),
                            borderRadius: BorderRadius.circular(99),
                          ),
                          child: Text(
                            '#$rank',
                            style: const TextStyle(
                              color: Colors.black,
                              fontSize: 10,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              item.judul,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                            ),
                          ),
                          if (item.safeVerified)
                            Padding(
                              padding: const EdgeInsets.only(left: 4),
                              child: Icon(Icons.verified_rounded, size: 15, color: cs.primary),
                            ),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '${item.kategori} • ${item.authorRole.toLowerCase() == 'member' ? 'Dari member @' : '@'}${item.authorName}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant),
                      ),
                      const SizedBox(height: 5),
                      Row(
                        children: [
                          Icon(Icons.download_rounded, size: 14, color: cs.primary),
                          const SizedBox(width: 3),
                          Text(
                            '${item.downloads}',
                            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                          ),
                          if (item.ratingCount > 0) ...[
                            const SizedBox(width: 10),
                            const Icon(Icons.star_rounded, size: 14, color: Color(0xFFF59E0B)),
                            const SizedBox(width: 2),
                            Text(
                              item.ratingAvg.toStringAsFixed(1),
                              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                            ),
                          ],
                          if (item.versi.isNotEmpty) ...[
                            const Spacer(),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                              decoration: BoxDecoration(
                                color: cs.primary.withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(99),
                              ),
                              child: Text(
                                'v${item.versi}',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  color: cs.primary,
                                ),
                              ),
                            ),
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

    Widget stat(IconData icon, String value, Color color) => Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: color),
            const SizedBox(width: 3),
            Text(value,
                style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700)),
          ],
        );

    return Card(
      child: AspectRatio(
        aspectRatio: 16 / 10,
        child: Stack(
          fit: StackFit.expand,
          children: [
            SmartImage(url: item.gambar, category: item.kategori),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  stops: [0.3, 1],
                  colors: [Colors.transparent, Color(0xF2050810)],
                ),
              ),
            ),
            Positioned(
              left: 12,
              right: 12,
              bottom: 12,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.kategori.toUpperCase(),
                    style: const TextStyle(
                        color: Color(0xFF5EF2C2), fontSize: 9.5, fontWeight: FontWeight.w900, letterSpacing: 1.2),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    item.judul,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.white, fontSize: 15, height: 1.15, fontWeight: FontWeight.w900),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      stat(Icons.download_rounded, '${item.downloads}', Colors.white70),
                      const SizedBox(width: 10),
                      if (item.ratingCount > 0)
                        stat(Icons.star_rounded, item.ratingAvg.toStringAsFixed(1), const Color(0xFFFBBF24)),
                    ],
                  ),
                ],
              ),
            ),
            if (item.featured)
              const Positioned(
                top: 10,
                right: 10,
                child: CircleAvatar(
                  radius: 14,
                  backgroundColor: Color(0xFF5EF2C2),
                  child: Icon(Icons.bolt_rounded, size: 18, color: Colors.black),
                ),
              ),
            Material(type: MaterialType.transparency, child: InkWell(onTap: onTap)),
          ],
        ),
      ),
    );
  }
}
