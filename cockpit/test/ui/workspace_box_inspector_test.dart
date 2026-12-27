import 'package:cockpit/app/cockpit/ui/widgets/workspace_box_inspector.dart';
import 'package:cockpit/app/core/domain/result.dart';
import 'package:cockpit/app/core/ui/themes/themes.dart';
import 'package:cockpit/i18n/strings.g.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final width in [320.0, 560.0]) {
    testWidgets('only name and optional role at $width', (tester) async {
      tester.view.physicalSize = Size(width, 600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      var closed = false;
      (String, String)? saved;
      await tester.pumpWidget(
        TranslationProvider(
          child: ShadcnApp(
            theme: buildTheme(brightness: Brightness.dark),
            home: Scaffold(
              child: WorkspaceBoxInspector(
                title: 'Shell',
                name: '',
                role: '',
                onClose: () => closed = true,
                onSave: (name, role) async {
                  saved = (name, role);
                  return const Success('ok');
                },
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(TextField), findsNWidgets(2));
      expect(find.byIcon(Icons.auto_fix_high), findsNothing);
      await tester.enterText(find.byType(TextField).first, 'Backend');
      await tester.tap(find.text(t.workspaceView.save));
      await tester.pumpAndSettle();
      expect(saved, ('Backend', ''));
      expect(closed, isTrue);
      expect(tester.takeException(), isNull);
    });
  }
}
