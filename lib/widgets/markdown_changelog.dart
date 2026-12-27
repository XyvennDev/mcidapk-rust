import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/rust_bridge.dart';

/// Pure-Flutter GitHub Markdown renderer for release changelogs (zero extra deps).
class MarkdownChangelog extends StatelessWidget {
  const MarkdownChangelog({super.key, required this.rawMarkdown});

  final String rawMarkdown;

  String? _extractCompareUrl(String raw) {
    final re = RegExp(r'full changelog\*?\*?:\s*(https://\S+)', caseSensitive: false);
    return re.firstMatch(raw)?.group(1)?.trim();
  }

  List<InlineSpan> _parseInline(String text, TextStyle base, ColorScheme cs) {
    final spans = <InlineSpan>[];
    final tokenRe = RegExp(r'(\*\*[^*]+\*\*|\*[^*]+\*|`[^`]+`|\[[^\]]+\]\(https?://[^)]+\))');
    var last = 0;

    for (final m in tokenRe.allMatches(text)) {
      if (m.start > last) {
        spans.add(TextSpan(text: text.substring(last, m.start), style: base));
      }
      final tok = m.group(0)!;
      if (tok.startsWith('**') && tok.endsWith('**')) {
        spans.add(TextSpan(
          text: tok.substring(2, tok.length - 2),
          style: base.copyWith(fontWeight: FontWeight.w800),
        ));
      } else if (tok.startsWith('*') && tok.endsWith('*')) {
        spans.add(TextSpan(
          text: tok.substring(1, tok.length - 1),
          style: base.copyWith(fontStyle: FontStyle.italic),
        ));
      } else if (tok.startsWith('`') && tok.endsWith('`')) {
        spans.add(WidgetSpan(
          alignment: PlaceholderAlignment.middle,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
            margin: const EdgeInsets.symmetric(horizontal: 1),
            decoration: BoxDecoration(
              color: cs.primary.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(5),
            ),
            child: Text(
              tok.substring(1, tok.length - 1),
              style: base.copyWith(
                fontFamily: 'monospace',
                fontSize: (base.fontSize ?? 12.5) - 1,
                color: cs.primary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ));
      } else if (tok.startsWith('[')) {
        final lm = RegExp(r'^\[([^\]]+)\]\((https?://[^)]+)\)$').firstMatch(tok);
        if (lm != null) {
          final label = lm.group(1)!;
          final url = lm.group(2)!;
          spans.add(WidgetSpan(
            alignment: PlaceholderAlignment.middle,
            child: InkWell(
              onTap: () async {
                    final safe = RustCore.instance.validateUrl(url);
                    if (safe == null) return;
                    try {
                      await launchUrl(Uri.parse(safe), mode: LaunchMode.externalApplication);
                    } catch (_) {}
                  },
              child: Text(
                label,
                style: base.copyWith(
                  color: cs.primary,
                  fontWeight: FontWeight.w700,
                  decoration: TextDecoration.underline,
                ),
              ),
            ),
          ));
        }
      }
      last = m.end;
    }
    if (last < text.length) {
      spans.add(TextSpan(text: text.substring(last), style: base));
    }
    return spans;
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final compareUrl = _extractCompareUrl(rawMarkdown);
    final cleaned = RustCore.instance.cleanChangelogMd(rawMarkdown);
    final baseStyle = Theme.of(context).textTheme.bodySmall?.copyWith(
          fontSize: 12.5,
          height: 1.45,
          color: cs.onSurface,
        ) ??
        const TextStyle(fontSize: 12.5, height: 1.45);

    final lines = cleaned.split('\n');
    final widgets = <Widget>[];

    for (final rawLine in lines) {
      final line = rawLine.trim();
      if (line.isEmpty) {
        widgets.add(const SizedBox(height: 6));
        continue;
      }

      if (line.startsWith('### ')) {
        widgets.add(Padding(
          padding: const EdgeInsets.only(top: 6, bottom: 3),
          child: Text(
            line.substring(4).trim(),
            style: baseStyle.copyWith(fontSize: 13, fontWeight: FontWeight.w800, color: cs.primary),
          ),
        ));
      } else if (line.startsWith('## ')) {
        widgets.add(Padding(
          padding: const EdgeInsets.only(top: 8, bottom: 4),
          child: Text(
            line.substring(3).trim(),
            style: baseStyle.copyWith(fontSize: 13.5, fontWeight: FontWeight.w900),
          ),
        ));
      } else if (line.startsWith('# ')) {
        widgets.add(Padding(
          padding: const EdgeInsets.only(top: 8, bottom: 4),
          child: Text(
            line.substring(2).trim(),
            style: baseStyle.copyWith(fontSize: 14.5, fontWeight: FontWeight.w900),
          ),
        ));
      } else if (line.startsWith('> ')) {
        widgets.add(Container(
          margin: const EdgeInsets.symmetric(vertical: 4),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: cs.primary.withValues(alpha: 0.08),
            border: Border(left: BorderSide(color: cs.primary, width: 3)),
            borderRadius: const BorderRadius.horizontal(right: Radius.circular(8)),
          ),
          child: Text.rich(TextSpan(children: _parseInline(line.substring(2), baseStyle, cs))),
        ));
      } else if (RegExp(r'^[-*•]\s+').hasMatch(line)) {
        final content = line.replaceFirst(RegExp(r'^[-*•]\s+'), '');
        widgets.add(Padding(
          padding: const EdgeInsets.only(bottom: 4),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 6, right: 8),
                child: Container(
                  width: 5,
                  height: 5,
                  decoration: BoxDecoration(color: cs.primary, shape: BoxShape.circle),
                ),
              ),
              Expanded(
                child: Text.rich(TextSpan(children: _parseInline(content, baseStyle, cs))),
              ),
            ],
          ),
        ));
      } else if (RegExp(r'^\d+\.\s+').hasMatch(line)) {
        final m = RegExp(r'^(\d+\.)\s+(.*)$').firstMatch(line)!;
        widgets.add(Padding(
          padding: const EdgeInsets.only(bottom: 4),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 22,
                child: Text(
                  m.group(1)!,
                  style: baseStyle.copyWith(fontWeight: FontWeight.w800, color: cs.primary),
                ),
              ),
              Expanded(
                child: Text.rich(TextSpan(children: _parseInline(m.group(2)!, baseStyle, cs))),
              ),
            ],
          ),
        ));
      } else {
        widgets.add(Padding(
          padding: const EdgeInsets.only(bottom: 4),
          child: Text.rich(TextSpan(children: _parseInline(line, baseStyle, cs))),
        ));
      }
    }

    if (widgets.isEmpty) {
      widgets.add(Text('Pembaruan performa, perbaikan bug, dan peningkatan stabilitas.',
          style: baseStyle));
    }

    if (compareUrl != null) {
      widgets.add(const SizedBox(height: 8));
      widgets.add(Align(
        alignment: Alignment.centerLeft,
        child: TextButton.icon(
          style: TextButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            minimumSize: Size.zero,
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
          onPressed: () async {
                  final safe = RustCore.instance.validateUrl(compareUrl);
                  if (safe == null) return;
                  try {
                    await launchUrl(Uri.parse(safe), mode: LaunchMode.externalApplication);
                  } catch (_) {}
                },
          icon: const Icon(Icons.open_in_new_rounded, size: 14),
          label: const Text('Lihat perbandingan versi di GitHub', style: TextStyle(fontSize: 11.5)),
        ),
      ));
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: widgets,
    );
  }
}
