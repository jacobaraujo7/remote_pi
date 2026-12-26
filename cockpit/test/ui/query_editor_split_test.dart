import 'package:cockpit/app/cockpit/ui/widgets/query_editor_split.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';

void main() {
  const editor = ValueKey('editor');
  const result = ValueKey('result');

  testWidgets(
    'small splits preserve the requested ratio and scroll to results',
    (tester) async {
      var height = 500.0;
      var details = false;
      var split = 0.85;
      late StateSetter update;
      await tester.pumpWidget(
        ShadcnApp(
          home: Center(
            child: StatefulBuilder(
              builder: (_, setState) {
                update = setState;
                return SizedBox(
                  height: height,
                  width: 420,
                  child: QueryEditorSplit(
                    split: split,
                    onChanged: (value) => setState(() => split = value),
                    editor: const SizedBox(key: editor),
                    parameters: details ? const SizedBox(height: 115) : null,
                    error: details ? const SizedBox(height: 64) : null,
                    result: const SizedBox(key: result),
                  ),
                );
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final initial = tester.getSize(find.byKey(editor));
      expect(initial.height, 390);
      for (final h in [200.0, 199.0, 140.0, 0.0, 160.0]) {
        update(() => height = h);
        await tester.pump();
        expect(tester.takeException(), isNull);
        expect(split, 0.85);
      }
      update(() => details = true);
      await tester.pump();
      await tester.ensureVisible(find.byKey(result, skipOffstage: false));
      await tester.pumpAndSettle();
      expect(tester.getSize(find.byKey(result)).height, greaterThan(0));
      expect(
        tester.getBottomLeft(find.byKey(result)).dy,
        lessThanOrEqualTo(
          tester.getBottomLeft(find.byType(QueryEditorSplit)).dy,
        ),
      );
      update(() {
        height = 500;
        details = false;
      });
      await tester.pumpAndSettle();
      expect(tester.getSize(find.byKey(editor)), initial);
      final divider =
          tester.getBottomLeft(find.byKey(editor)) + const Offset(50, 3);
      await tester.dragFrom(divider, const Offset(0, -100));
      await tester.pumpAndSettle();
      expect(split, lessThan(0.85));
      expect(
        tester.getSize(find.byKey(editor)).height,
        lessThan(initial.height),
      );
    },
  );
}
