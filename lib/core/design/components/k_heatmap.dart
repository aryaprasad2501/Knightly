import 'package:material_ui/material_ui.dart';

import '../theme/knightly_palette.dart';
import '../theme/theme_context.dart';
import '../tokens/k_spacing.dart';

/// A year of days as small squares: weeks are columns (oldest left), Monday
/// to Sunday top to bottom. Each value is 0–1 (how much was done; 0 shows as
/// a miss) or null (nothing expected). Month initials run along the top.
/// Painted in one pass (no per-cell widgets) so a year stays cheap.
class KHeatmap extends StatelessWidget {
  const KHeatmap({super.key, required this.cells, required this.firstDay, required this.semanticLabel});

  /// Column-major, 7 per week.
  final List<double?> cells;

  /// The date of the first cell (a Monday).
  final DateTime firstDay;

  /// The whole picture in words, for screen readers.
  final String semanticLabel;

  static const _monthLetters = ['J', 'F', 'M', 'A', 'M', 'J', 'J', 'A', 'S', 'O', 'N', 'D'];

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final style = context.textStyles.bodySmall?.copyWith(fontSize: 9, color: p.textMuted, height: 1);
    return Semantics(
      label: semanticLabel,
      excludeSemantics: true,
      child: LayoutBuilder(
        builder: (context, box) {
          final weeks = cells.length ~/ 7;
          const gap = 2.0;
          final cell = ((box.maxWidth - gap * (weeks - 1)) / weeks).clamp(3.0, 14.0);
          final width = weeks * cell + (weeks - 1) * gap;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Month initials over the week where each month begins.
              SizedBox(
                height: 12,
                width: width,
                child: Stack(
                  children: [
                    for (var w = 0; w < weeks; w++)
                      if (_monthStart(w) case final m?)
                        Positioned(
                          left: w * (cell + gap),
                          child: Text(_monthLetters[m - 1], style: style),
                        ),
                  ],
                ),
              ),
              const SizedBox(height: KSpacing.xxs),
              SizedBox(
                width: width,
                height: 7 * cell + 6 * gap,
                child: RepaintBoundary(
                  child: CustomPaint(
                    painter: _HeatPainter(cells: cells, cell: cell, gap: gap, p: p),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  /// The month that starts within week [w], or null.
  int? _monthStart(int w) {
    for (var d = 0; d < 7; d++) {
      final day = firstDay.add(Duration(days: w * 7 + d));
      if (day.day == 1) return day.month;
    }
    // The partial month at the start gets a label only when the next one
    // begins far enough away not to collide with it.
    if (w != 0) return null;
    for (var d = 7; d < 21; d++) {
      if (firstDay.add(Duration(days: d)).day == 1) return null;
    }
    return firstDay.month;
  }
}

class _HeatPainter extends CustomPainter {
  _HeatPainter({required this.cells, required this.cell, required this.gap, required this.p});

  final List<double?> cells;
  final double cell;
  final double gap;
  final KnightlyPalette p;

  @override
  void paint(Canvas canvas, Size size) {
    final empty = Paint()..color = p.outline.withValues(alpha: 0.35);
    final miss = Paint()..color = p.outline.withValues(alpha: 0.9);
    final fill = Paint();
    final radius = Radius.circular(cell * 0.22);
    for (var i = 0; i < cells.length; i++) {
      final rect = RRect.fromRectAndRadius(
        Rect.fromLTWH((i ~/ 7) * (cell + gap), (i % 7) * (cell + gap), cell, cell),
        radius,
      );
      final v = cells[i];
      if (v == null) {
        canvas.drawRRect(rect, empty);
      } else if (v <= 0) {
        canvas.drawRRect(rect, miss);
      } else {
        fill.color = Color.lerp(p.accentMuted, p.accentStrong, v.clamp(0.0, 1.0))!;
        canvas.drawRRect(rect, fill);
      }
    }
  }

  @override
  bool shouldRepaint(_HeatPainter old) => old.cells != cells || old.cell != cell || old.p != p;
}
