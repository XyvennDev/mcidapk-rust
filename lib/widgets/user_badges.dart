import 'package:material_ui/material_ui.dart';

/// Verified checkmark badge matching Mcid Hub web (`blue`, `teal`, `gold`, `red`).
class VerifiedCheck extends StatelessWidget {
  const VerifiedCheck({
    super.key,
    required this.badge,
    this.size = 15,
  });

  final String badge;
  final double size;

  static Color? colorFor(String badge) {
    switch (badge.trim().toLowerCase()) {
      case 'blue':
        return const Color(0xFF0EA5E9);
      case 'teal':
        return const Color(0xFF14B8A6);
      case 'gold':
        return const Color(0xFFF59E0B);
      case 'red':
        return const Color(0xFFEF4444);
      default:
        return null;
    }
  }

  static String labelFor(String badge) {
    switch (badge.trim().toLowerCase()) {
      case 'blue':
        return 'Terverifikasi (Biru)';
      case 'teal':
        return 'Terverifikasi (Tosca)';
      case 'gold':
        return 'Terverifikasi (Emas)';
      case 'red':
        return 'Admin Terverifikasi (Merah)';
      default:
        return '';
    }
  }

  @override
  Widget build(BuildContext context) {
    final col = colorFor(badge);
    if (col == null) return const SizedBox.shrink();
    return Tooltip(
      message: labelFor(badge),
      child: Icon(
        Icons.verified_rounded,
        size: size,
        color: col,
      ),
    );
  }
}

class RolePill extends StatelessWidget {
  const RolePill({super.key, required this.role});
  final String role;

  static Color colorFor(String role, ColorScheme cs) {
    switch (role.trim().toLowerCase()) {
      case 'admin':
        return const Color(0xFFEF4444);
      case 'coadmin':
        return const Color(0xFFF59E0B);
      case 'moderator':
        return const Color(0xFF3B82F6);
      case 'creator':
        return const Color(0xFF10B981);
      default:
        return cs.onSurfaceVariant;
    }
  }

  static String labelFor(String role) {
    switch (role.trim().toLowerCase()) {
      case 'admin':
        return 'ADMIN';
      case 'coadmin':
        return 'COADMIN';
      case 'moderator':
        return 'MODERATOR';
      case 'creator':
        return 'CREATOR';
      default:
        return 'MEMBER';
    }
  }

  @override
  Widget build(BuildContext context) {
    final r = role.trim().toLowerCase();
    if (r.isEmpty || r == 'member') return const SizedBox.shrink();
    final col = colorFor(r, Theme.of(context).colorScheme);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
      decoration: BoxDecoration(
        color: col.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(99),
      ),
      child: Text(
        labelFor(r),
        style: TextStyle(
          fontSize: 9,
          fontWeight: FontWeight.w900,
          color: col,
        ),
      ),
    );
  }
}
