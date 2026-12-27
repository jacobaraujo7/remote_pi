import 'package:cockpit/app/core/ui/overlay/app_popover_handler.dart';
import 'package:cockpit/app/cockpit/domain/entities/workspace_graph.dart';
import 'package:cockpit/app/cockpit/ui/widgets/workspace_box_list.dart';
import 'package:cockpit/app/core/ui/themes/themes.dart';
import 'package:cockpit/i18n/strings.g.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const entries = [
    GraphBox(
      id: 'b',
      title: 'Backend',
      role: 'Implement API',
      harness: 'codex',
      model: '',
      position: Offset.zero,
    ),
    GraphBox(
      id: 'a',
      title: 'Alpha',
      role: 'Review accessibility',
      harness: '',
      model: '',
      position: Offset.zero,
    ),
  ];
  testWidgets(
    'dragging the handle reorders without selecting or opening a terminal',
    (tester) async {
      var order = ['a', 'b'];
      var selections = 0;
      var configurations = 0;
      late StateSetter rebuild;
      await tester.pumpWidget(
        TranslationProvider(
          child: ShadcnApp(
            theme: buildTheme(brightness: Brightness.dark),
            home: Scaffold(
              child: StatefulBuilder(
                builder: (context, setState) {
                  rebuild = setState;
                  return WorkspaceBoxList(
                    entries: entries,
                    boxOrder: order,
                    onReorder: (value) => rebuild(() => order = value),
                    onSelect: (_) => selections++,
                    onContextMenu: (_, _, _) => configurations++,
                  );
                },
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      Future<void> dragHandle(Finder handle, double dy) async {
        final gesture = await tester.startGesture(tester.getCenter(handle));
        await gesture.moveBy(Offset(0, dy.sign * 20));
        await tester.pump();
        for (var step = 0; step < 10; step++) {
          await gesture.moveBy(Offset(0, dy / 10));
          await tester.pump(const Duration(milliseconds: 16));
        }
        await tester.pump(const Duration(milliseconds: 350));
        await gesture.up();
      }

      final handles = find.byType(ReorderableDragStartListener);
      await dragHandle(handles.first, 100);
      await tester.pumpAndSettle();
      expect(order, ['b', 'a']);
      expect(
        tester.getTopLeft(find.byKey(const ValueKey('box-row-b'))).dy,
        lessThan(tester.getTopLeft(find.byKey(const ValueKey('box-row-a'))).dy),
      );
      await dragHandle(find.byType(ReorderableDragStartListener).last, -100);
      await tester.pumpAndSettle();
      expect(order, ['a', 'b']);
      expect(selections, 0);
      expect(configurations, 0);
      expect(tester.takeException(), isNull);
    },
  );
  for (final brightness in Brightness.values) {
    for (final width in [540.0, 1440.0]) {
      testWidgets('list actions and layout at $width / $brightness', (
        tester,
      ) async {
        tester.view.resetPhysicalSize();
        tester.view.physicalSize = Size(width, 650);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        String? selected;
        String? configured;
        await tester.pumpWidget(
          TranslationProvider(
            child: ShadcnApp(
              theme: buildTheme(brightness: brightness),
              popoverHandler: const AppPopoverOverlayHandler(),
              menuHandler: const AppPopoverOverlayHandler(),
              home: Scaffold(
                child: WorkspaceBoxList(
                  entries: entries,
                  onSelect: (id) => selected = id,
                  onContextMenu: (_, _, box) => configured = box.id,
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('Backend'));
        await tester.pump();
        expect(selected, 'b');
        expect(find.text('Implement API'), findsOneWidget);
        expect(find.text('codex'), findsNothing);
        expect(find.byType(TextField), findsNothing);
        expect(configured, isNull);
        expect(find.byIcon(Icons.settings_outlined), findsNothing);
        await tester.longPress(find.text('Alpha'));
        await tester.pump();
        expect(configured, 'a');
        expect(selected, 'b');
        expect(tester.takeException(), isNull);
      });
    }
  }
}
