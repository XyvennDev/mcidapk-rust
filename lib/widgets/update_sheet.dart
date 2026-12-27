import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../models/models.dart';
import '../state/update_provider.dart';
import 'markdown_changelog.dart';
import 'modern_icons.dart';

Future<void> showUpdateDialog(BuildContext context, ReleaseInfo info) {
  return showDialog<void>(
    context: context,
    barrierDismissible: true,
    builder: (_) => Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      clipBehavior: Clip.antiAlias,
      child: UpdateSheet(info: info),
    ),
  );
}

class UpdateSheet extends ConsumerWidget {
  const UpdateSheet({super.key, required this.info});
  final ReleaseInfo info;

  String _formatSize(int bytes) {
    if (bytes <= 0) return '-';
    final mb = bytes / (1024 * 1024);
    return '${mb.toStringAsFixed(1)} MB';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cs = Theme.of(context).colorScheme;
    final st = ref.watch(updateDownloadProvider);
    final isSame = st.info?.version == info.version;
    final busy = isSame && st.busy;
    final hasFile = isSame && st.hasCachedFile && !busy;
    final progress = isSame ? st.progress : 0.0;
    final status = isSame ? st.status : '';
    final error = isSame ? st.error : null;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 22, 20, 22),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: cs.primaryContainer,
                  borderRadius: BorderRadius.circular(15),
                ),
                child: Center(
                  child: ModernIcon(
                    ModernIconName.update,
                    size: 24,
                    color: cs.onPrimaryContainer,
                    active: true,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Update v${info.version} Tersedia',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w900,
                          ),
                    ),
                    Text(
                      'Ukuran: ${_formatSize(info.sizeBytes)} • SHA-256 Rust',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: cs.onSurfaceVariant,
                          ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            width: double.infinity,
            constraints: const BoxConstraints(maxHeight: 220),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: cs.surfaceContainerHighest.withValues(alpha: 0.45),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: cs.outlineVariant.withValues(alpha: 0.2)),
            ),
            child: SingleChildScrollView(
              child: MarkdownChangelog(rawMarkdown: info.notes),
            ),
          ),
          if (busy) ...[
            const SizedBox(height: 14),
            LinearProgressIndicator(
              value: progress > 0 ? progress : null,
              borderRadius: BorderRadius.circular(99),
            ),
            const SizedBox(height: 6),
            Text(
              '$status ${(progress * 100).round()}% • Tetap berjalan jika popup ditutup',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: cs.primary,
                    fontSize: 11.5,
                  ),
            ),
          ] else if (hasFile) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                Icon(Icons.check_circle_rounded, color: cs.primary, size: 16),
                const SizedBox(width: 6),
                Text(
                  'File APK sudah siap dipasang (tanpa download ulang).',
                  style: TextStyle(fontSize: 12, color: cs.primary, fontWeight: FontWeight.w700),
                ),
              ],
            ),
          ],
          if (error != null) ...[
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(11),
              decoration: BoxDecoration(
                color: cs.errorContainer,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                error,
                style: TextStyle(color: cs.onErrorContainer, fontSize: 12.5, height: 1.35),
              ),
            ),
          ],
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: Text(busy ? 'Sembunyikan' : 'Nanti'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 2,
                child: FilledButton.icon(
                  onPressed: busy
                      ? null
                      : () => ref.read(updateDownloadProvider.notifier).startOrInstall(info),
                  icon: Icon(
                    hasFile ? Icons.install_mobile_rounded : Icons.download_rounded,
                    size: 18,
                  ),
                  label: Text(
                    busy
                        ? 'Mengunduh...'
                        : hasFile
                            ? 'Pasang Sekarang'
                            : 'Update Sekarang',
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
