import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../board_theme.dart';
import '../models.dart';

/// The crossword grid. Letters of a found word fly up from the word bubble
/// below the board into their cells; cells flash on repeats.
class CrosswordBoard extends StatelessWidget {
  final Puzzle puzzle;
  final Set<String> visible;
  final Set<String> flashing;
  final bool targeting;
  final ValueChanged<String>? onCellTap;
  final BoardTheme theme;

  /// Cells that just opened, in order, and a counter that changes each time.
  final List<String> fresh;
  final int freshId;

  const CrosswordBoard({
    super.key,
    required this.puzzle,
    required this.visible,
    this.flashing = const {},
    this.targeting = false,
    this.onCellTap,
    this.theme = classicTheme,
    this.fresh = const [],
    this.freshId = 0,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, box) {
      final cell = math.min(56.0, math.min(box.maxWidth / puzzle.cols, box.maxHeight / puzzle.rows));
      final gap = math.max(2.0, cell * .06);
      final width = cell * puzzle.cols, height = cell * puzzle.rows;
      // The word bubble sits just below the board area.
      final origin = Offset(box.maxWidth / 2 - (box.maxWidth - width) / 2,
          box.maxHeight + 22 - (box.maxHeight - height) / 2);
      return Center(
        child: SizedBox(
          width: width,
          height: height,
          child: Stack(clipBehavior: Clip.none, children: [
            for (final entry in puzzle.cells.entries)
              _positioned(entry.key, entry.value, cell, gap, origin),
          ]),
        ),
      );
    });
  }

  Widget _positioned(String key, String letter, double cell, double gap, Offset origin) {
    final parts = key.split(',');
    final x = int.parse(parts[0]), y = int.parse(parts[1]);
    final shown = visible.contains(key);
    final order = fresh.indexOf(key);
    final tile = _tile(key, letter, cell, shown);
    if (order < 0 || !shown) {
      return Positioned(
        left: x * cell + gap / 2, top: y * cell + gap / 2, width: cell - gap, height: cell - gap, child: tile);
    }
    final from = origin - Offset((x + .5) * cell, (y + .5) * cell);
    final start = (order * .08).clamp(0.0, .6);
    return Positioned(
      left: x * cell + gap / 2,
      top: y * cell + gap / 2,
      width: cell - gap,
      height: cell - gap,
      child: TweenAnimationBuilder<double>(
        key: ValueKey('fly$freshId$key'),
        tween: Tween(begin: 0, end: 1),
        duration: const Duration(milliseconds: 650),
        curve: Interval(start, math.min(1, start + .55), curve: Curves.easeOutCubic),
        builder: (_, t, child) => Transform.translate(
          offset: from * (1 - t),
          child: Transform.scale(scale: .7 + .3 * t, child: child),
        ),
        child: tile,
      ),
    );
  }

  Widget _tile(String key, String letter, double cell, bool shown) {
    final flash = flashing.contains(key);
    final canTarget = targeting && !shown;
    return GestureDetector(
        onTap: canTarget ? () => onCellTap?.call(key) : null,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 260),
          curve: Curves.easeOut,
          decoration: BoxDecoration(
            color: flash
                ? const Color(0xffffe58a)
                : shown
                    ? null
                    : (canTarget ? const Color(0xeefff1c2) : theme.empty),
            gradient: shown && !flash
                ? LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [theme.tileTop, theme.tileBottom],
                  )
                : null,
            borderRadius: BorderRadius.circular(cell * .16),
            border: Border.all(
              color: canTarget ? const Color(0xff16b04a) : theme.border,
              width: canTarget ? 2.4 : 1.4,
            ),
            boxShadow: const [BoxShadow(color: Color(0x66000000), blurRadius: 4, offset: Offset(0, 2))],
          ),
          alignment: Alignment.center,
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 320),
            transitionBuilder: (child, a) => ScaleTransition(
              scale: CurvedAnimation(parent: a, curve: Curves.elasticOut),
              child: child,
            ),
            child: shown
                ? Text(letter,
                    key: const ValueKey(true),
                    style: TextStyle(
                        fontSize: cell * .52,
                        fontWeight: FontWeight.w900,
                        color: flash ? const Color(0xff0a2a4d) : theme.letter,
                        height: 1.1))
                : const SizedBox.shrink(key: ValueKey(false)),
          ),
        ),
      );
  }
}
