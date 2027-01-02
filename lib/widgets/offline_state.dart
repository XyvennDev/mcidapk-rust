import 'package:material_ui/material_ui.dart';

class OfflineStateView extends StatelessWidget {
  const OfflineStateView({
    super.key,
    this.isOffline = true,
    this.title,
    this.message,
    required this.onRetry,
    this.compact = false,
  });

  final bool isOffline;
  final String? title;
  final String? message;
  final VoidCallback onRetry;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final displayTitle = title ??
        (isOffline ? 'Tidak Ada Koneksi Internet' : 'Gagal Memuat Data');
    final displayMsg = message ??
        (isOffline
            ? 'Sambungkan HP ke Wi-Fi atau data seluler, lalu coba lagi.'
            : 'Terjadi kendala saat menghubungi server. Silakan coba lagi.');

    if (compact) {
      return Container(
        margin: const EdgeInsets.fromLTRB(16, 8, 16, 4),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: cs.errorContainer.withValues(alpha: 0.9),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            Icon(
              isOffline ? Icons.wifi_off_rounded : Icons.cloud_off_rounded,
              size: 18,
              color: cs.onErrorContainer,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                displayTitle,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                  color: cs.onErrorContainer,
                ),
              ),
            ),
            TextButton(
              onPressed: onRetry,
              child: Text(
                'Coba Lagi',
                style: TextStyle(
                  fontWeight: FontWeight.w900,
                  color: cs.onErrorContainer,
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: isOffline
                    ? cs.errorContainer.withValues(alpha: 0.65)
                    : cs.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(24),
              ),
              child: Icon(
                isOffline ? Icons.wifi_off_rounded : Icons.cloud_off_rounded,
                size: 36,
                color: isOffline ? cs.error : cs.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              displayTitle,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 6),
            Text(
              displayMsg,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13.5,
                height: 1.45,
                color: cs.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                minimumSize: const Size(180, 48),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded),
              label: Text(
                isOffline ? 'Sambungkan & Coba Lagi' : 'Coba Lagi',
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
