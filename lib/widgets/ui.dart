import 'package:material_ui/material_ui.dart';

class HeroBar extends StatelessWidget implements PreferredSizeWidget {
  const HeroBar({super.key, this.title, this.actions, this.bottom, this.leading});

  final Widget? title;
  final List<Widget>? actions;
  final PreferredSizeWidget? bottom;
  final Widget? leading;

  @override
  Size get preferredSize => Size.fromHeight(84 + (bottom?.preferredSize.height ?? 0));

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return AppBar(
      toolbarHeight: 84,
      title: title,
      actions: actions,
      bottom: bottom,
      leading: leading,
      clipBehavior: Clip.antiAlias,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(32)),
      ),
      flexibleSpace: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [cs.primaryContainer, cs.tertiaryContainer],
          ),
        ),
        child: const SizedBox.expand(),
      ),
    );
  }
}

class NiceTile extends StatelessWidget {
  const NiceTile({super.key, this.leading, this.title, this.subtitle, this.trailing, this.onTap});

  final Widget? leading;
  final Widget? title;
  final Widget? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
      child: Material(
        color: cs.surfaceContainerHighest.withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(20),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                if (leading != null) ...[
                  Container(
                    constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
                    decoration: BoxDecoration(
                      color: cs.primary.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(15),
                    ),
                    child: Center(widthFactor: 1, heightFactor: 1, child: leading),
                  ),
                  const SizedBox(width: 14),
                ],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (title != null)
                        DefaultTextStyle.merge(
                          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                          child: title!,
                        ),
                      if (subtitle != null)
                        DefaultTextStyle.merge(
                          style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant),
                          child: subtitle!,
                        ),
                    ],
                  ),
                ),
                if (trailing != null) ...[const SizedBox(width: 8), trailing!],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
