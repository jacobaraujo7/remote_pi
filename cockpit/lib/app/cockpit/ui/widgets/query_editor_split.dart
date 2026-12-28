import 'dart:math' as math;
import 'dart:ui' show clampDouble;

import 'package:cockpit/app/core/ui/themes/themes.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';

/// Divisão vertical compartilhada pelos editores HTTP, SQL e Cypher.
/// O tamanho da janela só afeta a apresentação. O valor salvo na aba
/// muda exclusivamente quando o usuário arrasta o divisor.
class QueryEditorSplit extends StatelessWidget {
  const QueryEditorSplit({
    super.key,
    required this.split,
    required this.onChanged,
    required this.editor,
    required this.result,
    this.parameters,
    this.error,
  });

  final double split;
  final ValueChanged<double> onChanged;
  final Widget editor;
  final Widget result;
  final Widget? parameters;
  final Widget? error;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      // Em janelas compactas, reduza os mínimos de 90 e 110 sem
      // inverter os limites. Preserve uma área útil mesmo durante o resize.
      final height = math.max(140.0, box.maxHeight);
      final editorHeight = clampDouble(
        height * split,
        math.min(90.0, height * 0.4),
        height - math.min(110.0, height * 0.5),
      );
      return CustomScrollView(
        primary: false,
        slivers: [
          SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(height: editorHeight, child: editor),
                ?parameters,
                MouseRegion(
                  cursor: SystemMouseCursors.resizeUpDown,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onVerticalDragUpdate: (d) => onChanged(
                      ((editorHeight + d.delta.dy) / height).clamp(0.12, 0.85),
                    ),
                    child: SizedBox(
                      height: 7,
                      child: Center(
                        child: Container(
                          height: 1,
                          color: context.colors.border2,
                        ),
                      ),
                    ),
                  ),
                ),
                ?error,
              ],
            ),
          ),
          // Meça os parâmetros e o erro do Cypher pela altura real. Se o
          // resultado não couber, o painel inteiro pode rolar até ele.
          SliverLayoutBuilder(
            builder: (context, constraints) => SliverToBoxAdapter(
              child: SizedBox(
                height: math.max(
                  70.0,
                  constraints.viewportMainAxisExtent -
                      constraints.precedingScrollExtent,
                ),
                child: result,
              ),
            ),
          ),
        ],
      );
    },
  );
}
