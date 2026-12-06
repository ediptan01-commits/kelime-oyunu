import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../models.dart';
import '../theme.dart';

/// The crossword grid. Letters pop in when found; cells flash on repeats.
class CrosswordBoard extends StatelessWidget {
  final Puzzle puzzle;
  final Set<String> visible;
  final Set<String> flashing;
  final bool targeting;
  final ValueChanged<String>? onCellTap;

  const CrosswordBoard({
    super.key,
    required this.puzzle,
    required this.visible,
    this.flashing = const {},
    this.targeting = false,
    this.onCellTap,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, box) {
      final cell = math.min(56.0, math.min(box.maxWidth / puzzle.cols, box.maxHeight / puzzle.rows));
      final gap = math.max(2.0, cell * .06);
      return Center(
        child: SizedBox(
          width: cell * puzzle.cols,
          height: cell * puzzle.rows,
          child: Stack(children: [
            for (final entry in puzzle.cells.entries)
              _positioned(entry.key, entry.value, cell, gap),
          ]),
        ),
      );
    });
  }

  Widget _positioned(String key, String letter, double cell, double gap) {
    final parts = key.split(',');
    final x = int.parse(parts[0]), y = int.parse(parts[1]);
    final shown = visible.contains(key);
    final flash = flashing.contains(key);
    final canTarget = targeting && !shown;
    return Positioned(
      left: x * cell + gap / 2,
      top: y * cell + gap / 2,
      width: cell - gap,
      height: cell - gap,
      child: GestureDetector(
        onTap: canTarget ? () => onCellTap?.call(key) : null,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 260),
          curve: Curves.easeOut,
          decoration: BoxDecoration(
            color: flash
                ? const Color(0xffffe58a)
                : shown
                    ? null
                    : (canTarget ? const Color(0xeefff1c2) : const Color(0xd9fff6e0)),
            gradient: shown && !flash
                ? const LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0xffffffff), Color(0xffffe6b0)],
                  )
                : null,
            borderRadius: BorderRadius.circular(cell * .16),
            border: Border.all(
              color: canTarget ? Palette.green : Palette.goldDeep,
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
                        fontSize: cell * .52, fontWeight: FontWeight.w900, color: Palette.ink, height: 1.1))
                : const SizedBox.shrink(key: ValueKey(false)),
          ),
        ),
      ),
    );
  }
}
