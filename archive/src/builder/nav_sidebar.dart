// The navigation sidebar — the primary way to navigate the Valoric OS.
// Combines app-level navigation with the current project's file tree.
//
// Layout (top to bottom):
//   • Brand header (Valoric mark + name)
//   • App navigation (Home / Projects / Generate / History)
//   • File tree (when in builder mode — the project's own source)
//   • Bottom actions (Settings / Documentation)
//
// The sidebar is a pure projection: it reports taps up to the parent, which
// owns navigation state. It holds no business logic.

import 'package:flutter/material.dart';

import 'app_theme.dart';
import 'ide/file_tree.dart';

/// Identifiers for the app-level navigation destinations. The parent maps
/// these to actual routes/screens.
enum NavDestination {
  showcase,
  marketing,
  home,
  projects,
  generate,
  history,
  store,
  settings,
  docs,
}

class NavSidebar extends StatelessWidget {
  final String? selectedNodeId;
  final ValueChanged<String?>? onSelectNode;
  final NavDestination activeDestination;
  final ValueChanged<NavDestination> onNavigate;
  final bool showFileTree;

  const NavSidebar({
    super.key,
    this.selectedNodeId,
    this.onSelectNode,
    required this.activeDestination,
    required this.onNavigate,
    this.showFileTree = true,
  });

  @override
  Widget build(BuildContext context) {
    final fg = BuilderTheme.fgOf(context);
    final fgMuted = BuilderTheme.fgMutedOf(context);
    final border = BuilderTheme.borderOf(context);
    final accent = BuilderTheme.accent;

    return Container(
      width: 220,
      color: BuilderTheme.panelBgOf(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // ── Brand header ──────────────────────────────────────────────
          Container(
            height: 52,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: border)),
            ),
            child: Row(
              children: [
                SizedBox(
                  width: 24,
                  height: 24,
                  child: CustomPaint(
                    painter: _ValoricMark(color: accent),
                  ),
                ),
                const SizedBox(width: 10),
                Text(
                  'Valoric',
                  style: TextStyle(
                    color: fg,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.3,
                  ),
                ),
              ],
            ),
          ),

          // ── App navigation ────────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 10, 8, 4),
            child: Column(
              children: [
                _NavItem(
                  icon: Icons.palette_outlined,
                  label: 'Showcase',
                  dest: NavDestination.showcase,
                  active: activeDestination == NavDestination.showcase,
                  onTap: () => onNavigate(NavDestination.showcase),
                  badge: '●',
                ),
                _NavItem(
                  icon: Icons.info_outline,
                  label: 'Home',
                  dest: NavDestination.marketing,
                  active: activeDestination == NavDestination.marketing,
                  onTap: () => onNavigate(NavDestination.marketing),
                ),
                _NavItem(
                  icon: Icons.folder_outlined,
                  label: 'Projects',
                  dest: NavDestination.projects,
                  active: activeDestination == NavDestination.projects,
                  onTap: () => onNavigate(NavDestination.projects),
                ),
                _NavItem(
                  icon: Icons.auto_awesome_outlined,
                  label: 'Generate',
                  dest: NavDestination.generate,
                  active: activeDestination == NavDestination.generate,
                  onTap: () => onNavigate(NavDestination.generate),
                  badge: '●',
                ),
                _NavItem(
                  icon: Icons.history_outlined,
                  label: 'History',
                  dest: NavDestination.history,
                  active: activeDestination == NavDestination.history,
                  onTap: () => onNavigate(NavDestination.history),
                ),
                _NavItem(
                  icon: Icons.storefront_outlined,
                  label: 'Store',
                  dest: NavDestination.store,
                  active: activeDestination == NavDestination.store,
                  onTap: () => onNavigate(NavDestination.store),
                  badge: '●',
                ),
              ],
            ),
          ),

          const Divider(height: 1),

          // ── File tree (builder mode) ──────────────────────────────────
          if (showFileTree) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 6),
              child: Row(
                children: [
                  Icon(Icons.account_tree_outlined, size: 13, color: fgMuted),
                  const SizedBox(width: 6),
                  Text(
                    'EXPLORE',
                    style: TextStyle(
                      color: fgMuted,
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.2,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: FileTree(
                selectedNodeId: selectedNodeId,
                onSelectNode: onSelectNode ?? (_) {},
              ),
            ),
          ] else
            const Spacer(),

          const Divider(height: 1),

          // ── Bottom actions ────────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 4, 8, 10),
            child: Column(
              children: [
                _NavItem(
                  icon: Icons.settings_outlined,
                  label: 'Settings',
                  dest: NavDestination.settings,
                  active: activeDestination == NavDestination.settings,
                  onTap: () => onNavigate(NavDestination.settings),
                ),
                _NavItem(
                  icon: Icons.menu_book_outlined,
                  label: 'Documentation',
                  dest: NavDestination.docs,
                  active: activeDestination == NavDestination.docs,
                  onTap: () => onNavigate(NavDestination.docs),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final NavDestination dest;
  final bool active;
  final VoidCallback onTap;
  final String? badge;

  const _NavItem({
    required this.icon,
    required this.label,
    required this.dest,
    required this.active,
    required this.onTap,
    this.badge,
  });

  @override
  Widget build(BuildContext context) {
    final fg = BuilderTheme.fgOf(context);
    final fgMuted = BuilderTheme.fgMutedOf(context);
    final accent = BuilderTheme.accent;

    return Padding(
      padding: const EdgeInsets.only(bottom: 2),
      child: Material(
        color: active ? accent.withValues(alpha: 0.12) : Colors.transparent,
        borderRadius: BorderRadius.circular(6),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(6),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
            child: Row(
              children: [
                Icon(icon, size: 16, color: active ? accent : fgMuted),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    label,
                    style: TextStyle(
                      color: active ? accent : fg,
                      fontSize: 12.5,
                      fontWeight: active ? FontWeight.w600 : FontWeight.w400,
                    ),
                  ),
                ),
                if (badge != null)
                  Text(badge!,
                      style: TextStyle(color: accent, fontSize: 8)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The Valoric mark — a hexagon with an inner V, drawn with CustomPaint so it
/// scales crisply at any size and needs no asset file.
class _ValoricMark extends CustomPainter {
  final Color color;
  _ValoricMark({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..strokeJoin = StrokeJoin.round;

    final w = size.width;
    final h = size.height;
    final cx = w / 2;
    final cy = h / 2;
    final r = w * 0.42;

    // Hexagon: 6 vertices at 60° intervals starting from top
    final path = Path();
    for (var i = 0; i < 6; i++) {
      final angle = (i * 60 - 90) * 3.14159 / 180;
      final hx = cx + r * (angle == 0 ? 0 : (i == 1 || i == 2 ? 0.866 : (i == 4 || i == 5 ? -0.866 : (i == 0 ? 0 : 0))));
      final hy = cy + r * (i == 0 ? -1 : (i == 3 ? 1 : (i == 1 || i == 5 ? -0.5 : 0.5)));
      if (i == 0) {
        path.moveTo(hx, hy);
      } else {
        path.lineTo(hx, hy);
      }
    }
    path.close();
    canvas.drawPath(path, paint);

    // Inner V
    final vPaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(cx - r * 0.3, cy - r * 0.15),
      Offset(cx, cy + r * 0.35),
      vPaint,
    );
    canvas.drawLine(
      Offset(cx, cy + r * 0.35),
      Offset(cx + r * 0.3, cy - r * 0.15),
      vPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _ValoricMark oldDelegate) =>
      oldDelegate.color != color;
}
