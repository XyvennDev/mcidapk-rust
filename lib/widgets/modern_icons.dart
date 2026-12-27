import 'package:material_ui/material_ui.dart';

enum ModernIconName {
  home,
  explore,
  chat,
  profile,
  settings,
  send,
  reply,
  copy,
  studio,
  bookmark,
  update,
  share,
  web,
  search,
  download,
  star,
}

class ModernIcon extends StatelessWidget {
  const ModernIcon(
    this.name, {
    super.key,
    this.size = 22,
    this.color,
    this.active = false,
  });

  final ModernIconName name;
  final double size;
  final Color? color;
  final bool active;

  IconData get _data {
    switch (name) {
      case ModernIconName.home:
        return active ? Icons.cottage_rounded : Icons.cottage_outlined;
      case ModernIconName.explore:
        return active ? Icons.explore_rounded : Icons.explore_outlined;
      case ModernIconName.chat:
        return active ? Icons.forum_rounded : Icons.forum_outlined;
      case ModernIconName.profile:
        return active ? Icons.account_circle_rounded : Icons.account_circle_outlined;
      case ModernIconName.settings:
        return active ? Icons.tune_rounded : Icons.tune_rounded;
      case ModernIconName.send:
        return active ? Icons.send_rounded : Icons.send_rounded;
      case ModernIconName.reply:
        return active ? Icons.reply_rounded : Icons.reply_rounded;
      case ModernIconName.copy:
        return active ? Icons.content_copy_rounded : Icons.content_copy_rounded;
      case ModernIconName.studio:
        return active ? Icons.auto_awesome_mosaic_rounded : Icons.auto_awesome_mosaic_rounded;
      case ModernIconName.bookmark:
        return active ? Icons.bookmark_rounded : Icons.bookmark_outline_rounded;
      case ModernIconName.update:
        return active ? Icons.rocket_launch_rounded : Icons.rocket_launch_rounded;
      case ModernIconName.share:
        return active ? Icons.ios_share_rounded : Icons.ios_share_rounded;
      case ModernIconName.web:
        return active ? Icons.public_rounded : Icons.public_rounded;
      case ModernIconName.search:
        return active ? Icons.search_rounded : Icons.search_rounded;
      case ModernIconName.download:
        return active ? Icons.download_rounded : Icons.download_rounded;
      case ModernIconName.star:
        return active ? Icons.star_rounded : Icons.star_outline_rounded;
    }
  }

  @override
  Widget build(BuildContext context) => Icon(_data, size: size, color: color);
}
