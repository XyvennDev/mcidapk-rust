import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/config.dart';
import '../core/rust_bridge.dart';
import '../core/secure_store.dart';
import '../models/models.dart';
import 'markdown_changelog.dart';
import 'smart_image.dart';

final Set<String> _shownPopupIdsThisLaunch = <String>{};

Future<void> maybeShowAnnouncementPopup(
  BuildContext context, {
  required List<SitePopup> popups,
  required SecureStore store,
}) async {
  if (popups.isEmpty) return;

  Map<String, dynamic> state = {};
  try {
    final raw = await store.readPopupState();
    if (raw != null && raw.isNotEmpty) {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) state = decoded;
    }
  } catch (_) {}

  final now = DateTime.now();
  final todayKey = '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';

  SitePopup? candidate;
  for (final p in popups) {
    if (!p.active) continue;
    if (_shownPopupIdsThisLaunch.contains(p.id)) continue;

    final saved = state[p.id]?.toString() ?? '';
    if (p.dismissMode == 'once' && saved == 'dismissed') continue;
    if (p.dismissMode == 'daily' && saved == todayKey) continue;

    candidate = p;
    break;
  }

  if (candidate == null || !context.mounted) return;
  _shownPopupIdsThisLaunch.add(candidate.id);

  await showDialog<void>(
    context: context,
    barrierDismissible: true,
    builder: (ctx) => AnnouncementPopupDialog(
      popup: candidate!,
      onDismiss: () async {
        if (candidate!.dismissMode == 'once') {
          state[candidate.id] = 'dismissed';
          await store.savePopupState(jsonEncode(state));
        } else if (candidate.dismissMode == 'daily') {
          state[candidate.id] = todayKey;
          await store.savePopupState(jsonEncode(state));
        }
        if (ctx.mounted) Navigator.of(ctx).pop();
      },
    ),
  );
}

class AnnouncementPopupDialog extends StatelessWidget {
  const AnnouncementPopupDialog({
    super.key,
    required this.popup,
    required this.onDismiss,
  });

  final SitePopup popup;
  final VoidCallback onDismiss;

  Future<void> _openCta() async {
    final resolved = AppConfig.resolveUrl(popup.ctaUrl);
    final safe = RustCore.instance.validateUrl(resolved);
    if (safe == null) return;
    try {
      await launchUrl(Uri.parse(safe), mode: LaunchMode.externalApplication);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final imgUrl = AppConfig.resolveUrl(popup.imageUrl);
    final hasImage = imgUrl.isNotEmpty;
    final hasCta = popup.ctaLabel.trim().isNotEmpty && popup.ctaUrl.trim().isNotEmpty;

    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      clipBehavior: Clip.antiAlias,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 440,
          maxHeight: MediaQuery.of(context).size.height * 0.82,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (hasImage)
              Stack(
                children: [
                  AspectRatio(
                    aspectRatio: 16 / 9,
                    child: SmartImage(url: imgUrl, fit: BoxFit.cover),
                  ),
                  Positioned(
                    top: 10,
                    right: 10,
                    child: IconButton.filledTonal(
                      onPressed: onDismiss,
                      icon: const Icon(Icons.close_rounded, size: 18),
                    ),
                  ),
                ],
              ),
            Flexible(
              child: SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(20, hasImage ? 16 : 20, 20, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            popup.title,
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w900,
                              height: 1.25,
                            ),
                          ),
                        ),
                        if (!hasImage)
                          IconButton(
                            onPressed: onDismiss,
                            icon: const Icon(Icons.close_rounded),
                          ),
                      ],
                    ),
                    if (popup.body.trim().isNotEmpty) ...[
                      const SizedBox(height: 10),
                      MarkdownChangelog(rawMarkdown: popup.body),
                    ],
                  ],
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 16),
              decoration: BoxDecoration(
                color: cs.surfaceContainerLow,
                border: Border(
                  top: BorderSide(color: cs.outlineVariant.withValues(alpha: 0.25)),
                ),
              ),
              child: Row(
                children: [
                  if (hasCta) ...[
                    Expanded(
                      child: OutlinedButton(
                        onPressed: onDismiss,
                        child: const Text('Tutup'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      flex: 2,
                      child: FilledButton.icon(
                        onPressed: () {
                          _openCta();
                          onDismiss();
                        },
                        icon: const Icon(Icons.open_in_new_rounded, size: 16),
                        label: Text(
                          popup.ctaLabel,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                  ] else
                    Expanded(
                      child: FilledButton(
                        onPressed: onDismiss,
                        child: const Text('Mengerti'),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
