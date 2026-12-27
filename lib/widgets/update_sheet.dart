import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../models/models.dart';
import '../state/providers.dart';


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

class UpdateSheet extends ConsumerStatefulWidget {
  const UpdateSheet({super.key, required this.info});
  final ReleaseInfo info;

  @override
  ConsumerState<UpdateSheet> createState() => _UpdateSheetState();
}

class _UpdateSheetState extends ConsumerState<UpdateSheet> {
  bool _busy = false;
  double _progress = 0;
  String _status = '';
  String? _error;

  String _formatSize(int bytes) {
    if (bytes <= 0) return '-';
    final mb = bytes / (1024 * 1024);
    return '${mb.toStringAsFixed(1)} MB';
  }

  Future<void> _startUpdate() async {
    setState(() {
      _busy = true;
      _error = null;
      _progress = 0;
      _status = 'Memulai unduhan...';
    });
    try {
      final updater = ref.read(updaterServiceProvider);
      final apkPath = await updater.downloadAndVerify(
        widget.info,
        onProgress: (p, msg) {
          if (!mounted) return;
          setState(() {
            _progress = p;
            _status = msg;
          });
        },
      );
      if (!mounted) return;
      setState(() => _status = 'Membuka installer Android...');
      await updater.installApk(apkPath);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: cs.outlineVariant,
                borderRadius: BorderRadius.circular(99),
              ),
            ),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              CircleAvatar(
                radius: 22,
                backgroundColor: cs.primaryContainer,
                child: Icon(Icons.system_update_rounded, color: cs.onPrimaryContainer),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Update v${widget.info.version} Tersedia',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                    ),
                    Text(
                      'Ukuran: ${_formatSize(widget.info.sizeBytes)} • SHA-256 Rust',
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
            constraints: const BoxConstraints(maxHeight: 150),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: cs.surfaceContainerHighest.withValues(alpha: 0.45),
              borderRadius: BorderRadius.circular(16),
            ),
            child: SingleChildScrollView(
              child: Text(widget.info.notes, style: Theme.of(context).textTheme.bodySmall),
            ),
          ),
          if (_busy) ...[
            const SizedBox(height: 16),
            LinearProgressIndicator(
              value: _progress > 0 ? _progress : null,
              borderRadius: BorderRadius.circular(99),
            ),
            const SizedBox(height: 8),
            Text(
              '$_status ${(_progress * 100).round()}%',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(color: cs.primary),
            ),
          ],
          if (_error != null) ...[
            const SizedBox(height: 12),
            Text(_error!, style: TextStyle(color: cs.error, fontSize: 13)),
          ],
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: _busy ? null : () => Navigator.of(context).pop(),
                  child: const Text('Nanti'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 2,
                child: FilledButton.icon(
                  onPressed: _busy ? null : _startUpdate,
                  icon: const Icon(Icons.download_rounded),
                  label: Text(_busy ? 'Memproses...' : 'Update Sekarang'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
