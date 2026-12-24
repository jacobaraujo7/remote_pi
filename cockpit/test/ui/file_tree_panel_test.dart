import 'package:cockpit/app/core/ui/overlay/app_popover_handler.dart';
import 'dart:async';

import 'package:cockpit/app/cockpit/domain/entities/file_node.dart';
import 'package:cockpit/app/cockpit/domain/entities/git_commit.dart';
import 'package:cockpit/app/cockpit/domain/entities/git_file_status.dart';
import 'package:cockpit/app/cockpit/ui/widgets/file_tree_panel.dart';
import 'package:cockpit/app/core/domain/entities/app_settings.dart';
import 'package:cockpit/app/core/domain/entities/automation.dart';
import 'package:cockpit/app/core/domain/exceptions/automation_error.dart';
import 'package:cockpit/app/core/domain/result.dart';
import 'package:cockpit/app/core/ui/themes/themes.dart';
import 'package:cockpit/app/core/ui/widgets/app_tooltip.dart';
import 'package:cockpit/i18n/strings.g.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';

void main() {
  testWidgets('folder Open keeps copy outside and agents below the separator', (
    tester,
  ) async {
    LocaleSettings.setLocale(AppLocale.en);
    const name = 'folder';
    const path = '/workspace/folder';
    (String, String?)? opened;
    await tester.pumpWidget(
      TranslationProvider(
        child: ShadcnApp(
          theme: buildTheme(brightness: Brightness.dark),
          popoverHandler: const AppPopoverOverlayHandler(),
          menuHandler: const AppPopoverOverlayHandler(),
          home: Scaffold(
            child: FileTreePanel(
              rootPath: '/workspace',
              revision: 1,
              listChildren: (_) async => [
                FileNode(name: name, path: path, isDirectory: true),
              ],
              gitStatusOf: (_) => null,
              onOpenFile: (_) {},

              onOpenDiff: (_) {},
              isGitRepo: false,
              changedPaths: const [],
              onOpenWith: (_) {},
              onCreateInFolder: (dir, {command}) => opened = (dir, command),
              agentLaunchers: const [
                TreeAgentLauncher(
                  label: 'Claude',
                  command: 'claude',
                  assetPath: 'assets/harness_icons/claudecode.svg',
                  monochrome: false,
                ),
              ],
              onCreate: (_, _, _) async => const Success(null),
              onRename: (_, _) async => const Success(null),
              onDelete: (_) async => const Success(null),
              onMove: (_, _) async => const Success(null),
              onCopy: (_) {},
              onCut: (_) {},
              onPaste: (_) async => const Success(null),
              canPaste: false,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text(name), buttons: kSecondaryMouseButton);
    await tester.pumpAndSettle();
    expect(find.text('Copy'), findsOneWidget);
    expect(find.text('Terminal'), findsNothing);
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    final agent = find.text('Claude');
    expect(find.text('Open in Claude'), findsNothing);
    expect(find.text('Copy absolute path'), findsOneWidget);
    expect(find.text('Copy relative path'), findsOneWidget);
    expect(find.byType(MenuDivider), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('Terminal')).dy,
      lessThan(tester.getTopLeft(find.text('File Manager')).dy),
    );
    expect(
      tester.getTopLeft(find.text('File Manager')).dy,
      lessThan(tester.getTopLeft(find.byType(MenuDivider)).dy),
    );
    expect(
      tester.getTopLeft(find.byType(MenuDivider)).dy,
      lessThan(tester.getTopLeft(agent).dy),
    );
    await tester.tap(agent);
    await tester.pumpAndSettle();
    expect(opened, (path, 'claude'));
  });
  for (final (extension, action) in [
    ('orc', 'JSON'),
    ('ORC', 'JSON'),
    ('orchestration', 'JSON'),
    ('board', 'Markdown'),
    ('BOARD', 'Markdown'),
  ]) {
    testWidgets('opens .$extension with the source action from the file menu', (
      tester,
    ) async {
      LocaleSettings.setLocale(AppLocale.en);
      final name = 'agents.$extension';
      final path = '/workspace/$name';
      String? sourcePath;
      var appOpens = 0;
      await tester.pumpWidget(
        TranslationProvider(
          child: ShadcnApp(
            theme: buildTheme(brightness: Brightness.dark),
            popoverHandler: const AppPopoverOverlayHandler(),
            menuHandler: const AppPopoverOverlayHandler(),
            home: Scaffold(
              child: FileTreePanel(
                rootPath: '/workspace',
                revision: 1,
                listChildren: (_) async => [
                  FileNode(name: name, path: path, isDirectory: false),
                ],
                gitStatusOf: (_) => null,
                onOpenFile: (_) => appOpens++,
                onOpenAsSource: (path) => sourcePath = path,
                onOpenDiff: (_) {},
                isGitRepo: false,
                changedPaths: const [],
                onOpenWith: (_) {},
                onCreateInFolder: (_, {command}) {},
                onCreate: (_, _, _) async => const Success(null),
                onRename: (_, _) async => const Success(null),
                onDelete: (_) async => const Success(null),
                onMove: (_, _) async => const Success(null),
                onCopy: (_) {},
                onCut: (_) {},
                onPaste: (_) async => const Success(null),
                canPaste: false,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text(name), buttons: kSecondaryMouseButton);
      await tester.pumpAndSettle();
      expect(find.text(action), findsNothing);
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      expect(find.text('Open'), findsOneWidget);
      expect(find.text('Cockpit'), findsOneWidget);
      expect(find.text('Default App'), findsOneWidget);
      expect(find.text(action), findsOneWidget);
      await tester.tap(find.text(action));
      await tester.pumpAndSettle();
      expect(sourcePath, path);
      expect(appOpens, 0);
    });
  }

  group('FileTreePanel selection', () {
    testWidgets('reveal returns to Files and scrolls the target into view', (
      tester,
    ) async {
      const target = '/workspace/deep-target.dart';
      var revealGen = 0;
      String? revealPath;
      String? selectedPath;
      late StateSetter rebuild;

      await tester.pumpWidget(
        TranslationProvider(
          child: ShadcnApp(
            theme: buildTheme(brightness: Brightness.dark),
            home: Scaffold(
              child: SizedBox(
                height: 180,
                child: StatefulBuilder(
                  builder: (context, setState) {
                    rebuild = setState;
                    return FileTreePanel(
                      rootPath: '/workspace',
                      revision: 1,
                      selectedPath: selectedPath,
                      revealPath: revealPath,
                      revealGen: revealGen,
                      listChildren: (_) async => [
                        for (var i = 0; i < 20; i++)
                          FileNode(
                            name: 'file-$i.dart',
                            path: '/workspace/file-$i.dart',
                            isDirectory: false,
                          ),
                        const FileNode(
                          name: 'deep-target.dart',
                          path: target,
                          isDirectory: false,
                        ),
                      ],
                      gitStatusOf: (_) => null,
                      onOpenFile: (_) {},
                      onOpenDiff: (_) {},
                      isGitRepo: true,
                      changedPaths: const ['/workspace/change.dart'],
                      onOpenWith: (_) {},
                      onCreateInFolder: (_, {command}) {},
                      onCreate: (_, _, _) async => const Success(null),
                      onRename: (_, _) async => const Success(null),
                      onDelete: (_) async => const Success(null),
                      onMove: (_, _) async => const Success(null),
                      onCopy: (_) {},
                      onCut: (_) {},
                      onPaste: (_) async => const Success(null),
                      canPaste: false,
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('source-control-tab')));
      await tester.pumpAndSettle();
      expect(find.text('deep-target.dart'), findsNothing);

      rebuild(() {
        selectedPath = target;
        revealPath = target;
        revealGen++;
      });
      await tester.pumpAndSettle();

      expect(find.text('deep-target.dart'), findsOneWidget);
      final scrollables = tester.stateList<ScrollableState>(
        find.descendant(
          of: find.byType(FileTreePanel),
          matching: find.byType(Scrollable),
        ),
      );
      expect(
        scrollables.any(
          (state) => state.position.hasPixels && state.position.pixels > 0,
        ),
        isTrue,
      );
    });

    testWidgets('reveal expands nested parents for a leaf file', (
      tester,
    ) async {
      const target = '/workspace/app.js.map';
      var revealGen = 0;
      String? revealPath;
      Map<String, String> patterns = const {
        '*.ts': r'${capture}.js',
        '*.js': r'${capture}.js.map',
      };
      late StateSetter rebuild;

      await tester.pumpWidget(
        TranslationProvider(
          child: ShadcnApp(
            theme: buildTheme(brightness: Brightness.dark),
            home: Scaffold(
              child: StatefulBuilder(
                builder: (context, setState) {
                  rebuild = setState;
                  return FileTreePanel(
                    rootPath: '/workspace',
                    revision: 1,
                    revealPath: revealPath,
                    revealGen: revealGen,
                    fileNestingPatterns: patterns,
                    listChildren: (_) async => const [
                      FileNode(
                        name: 'app.ts',
                        path: '/workspace/app.ts',
                        isDirectory: false,
                      ),
                      FileNode(
                        name: 'app.js',
                        path: '/workspace/app.js',
                        isDirectory: false,
                      ),
                      FileNode(
                        name: 'app.js.map',
                        path: target,
                        isDirectory: false,
                      ),
                    ],
                    gitStatusOf: (_) => null,
                    onOpenFile: (_) {},
                    onOpenDiff: (_) {},
                    isGitRepo: false,
                    changedPaths: const [],
                    onOpenWith: (_) {},
                    onCreateInFolder: (_, {command}) {},
                    onCreate: (_, _, _) async => const Success(null),
                    onRename: (_, _) async => const Success(null),
                    onDelete: (_) async => const Success(null),
                    onMove: (_, _) async => const Success(null),
                    onCopy: (_) {},
                    onCut: (_) {},
                    onPaste: (_) async => const Success(null),
                    canPaste: false,
                  );
                },
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('app.js.map'), findsNothing);

      rebuild(() => patterns = const {});
      await tester.pumpAndSettle();
      expect(find.text('app.js.map'), findsOneWidget);
      rebuild(
        () => patterns = const {
          '*.ts': r'${capture}.js',
          '*.js': r'${capture}.js.map',
        },
      );
      await tester.pumpAndSettle();
      expect(find.text('app.js.map'), findsNothing);

      rebuild(() {
        revealPath = target;
        revealGen++;
      });
      await tester.pumpAndSettle();
      expect(find.text('app.js.map'), findsOneWidget);
    });

    testWidgets(
      'clicking on a file triggers onSelectFile and onTapFile callbacks',
      (tester) async {
        String? selectedFile;
        String? tappedFile;

        await tester.pumpWidget(
          TranslationProvider(
            child: ShadcnApp(
              theme: buildTheme(brightness: Brightness.dark),
              home: Scaffold(
                child: FileTreePanel(
                  rootPath: '/workspace',
                  revision: 1,
                  listChildren: (path) async {
                    if (path == '/workspace') {
                      return const [
                        FileNode(
                          name: 'file1.txt',
                          path: '/workspace/file1.txt',
                          isDirectory: false,
                        ),
                      ];
                    }
                    return const [];
                  },
                  gitStatusOf: (path) => null,
                  onOpenFile: (path) {},
                  onTapFile: (path) {
                    tappedFile = path;
                  },
                  onSelectFile: (path) {
                    selectedFile = path;
                  },
                  onOpenDiff: (path) {},
                  isGitRepo: false,
                  changedPaths: const [],
                  onOpenWith: (path) {},
                  onCreateInFolder: (sub, {command}) {},
                  onCreate: (parentDir, name, isFolder) async =>
                      const Success(null),
                  onRename: (path, newName) async => const Success(null),
                  onDelete: (path) async => const Success(null),
                  onMove: (path, targetDir) async => const Success(null),
                  onCopy: (_) {},
                  onCut: (_) {},
                  onPaste: (_) async => const Success(null),
                  canPaste: false,
                ),
              ),
            ),
          ),
        );

        // Wait for lazy-loading to complete and rebuild
        await tester.pumpAndSettle();

        // Find the file node in the tree
        final fileFinder = find.text('file1.txt');
        expect(fileFinder, findsOneWidget);

        // Click on the file
        await tester.tap(fileFinder);
        await tester.pumpAndSettle();

        // Verify that callbacks were invoked with the correct file path
        expect(selectedFile, '/workspace/file1.txt');
        expect(tappedFile, '/workspace/file1.txt');
      },
    );

    testWidgets('source control alternates between list and tree views', (
      tester,
    ) async {
      const changedPath = '/workspace/lib/app/main.dart';

      await tester.pumpWidget(
        TranslationProvider(
          child: ShadcnApp(
            theme: buildTheme(brightness: Brightness.dark),
            home: Scaffold(
              child: FileTreePanel(
                rootPath: '/workspace',
                revision: 1,
                listChildren: (_) async => const [],
                gitStatusOf: (path) =>
                    path == changedPath ? GitFileStatus.modified : null,
                onOpenFile: (_) {},
                onOpenDiff: (_) {},
                isGitRepo: true,
                changedPaths: const [changedPath],
                onOpenWith: (_) {},
                onCreateInFolder: (_, {command}) {},
                onCreate: (_, _, _) async => const Success(null),
                onRename: (_, _) async => const Success(null),
                onDelete: (_) async => const Success(null),
                onMove: (_, _) async => const Success(null),
                onCopy: (_) {},
                onCut: (_) {},
                onPaste: (_) async => const Success(null),
                canPaste: false,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('source-control-tab')));
      await tester.pumpAndSettle();

      expect(find.text('main.dart'), findsOneWidget);
      expect(find.text('lib/app'), findsOneWidget);

      await tester.tap(
        find.byKey(const ValueKey('source-control-view-toggle')),
      );
      await tester.pumpAndSettle();

      expect(find.text('lib/app'), findsNothing);
      expect(find.text('lib'), findsOneWidget);
      expect(find.text('app'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('source-control-file:$changedPath')),
        findsOneWidget,
      );

      await tester.tap(
        find.byKey(const ValueKey('source-control-view-toggle')),
      );
      await tester.pumpAndSettle();

      expect(find.text('lib/app'), findsOneWidget);
    });

    testWidgets('toggling the view mode reports it back for persistence', (
      tester,
    ) async {
      const changedPath = '/workspace/lib/app/main.dart';
      final reported = <SourceControlViewMode>[];

      await tester.pumpWidget(
        TranslationProvider(
          child: ShadcnApp(
            theme: buildTheme(brightness: Brightness.dark),
            home: Scaffold(
              child: FileTreePanel(
                rootPath: '/workspace',
                revision: 1,
                onSourceControlViewModeChanged: reported.add,
                listChildren: (_) async => const [],
                gitStatusOf: (_) => GitFileStatus.modified,
                onOpenFile: (_) {},
                onOpenDiff: (_) {},
                isGitRepo: true,
                changedPaths: const [changedPath],
                unstagedPaths: const [changedPath],
                onOpenWith: (_) {},
                onCreateInFolder: (_, {command}) {},
                onCreate: (_, _, _) async => const Success(null),
                onRename: (_, _) async => const Success(null),
                onDelete: (_) async => const Success(null),
                onMove: (_, _) async => const Success(null),
                onCopy: (_) {},
                onCut: (_) {},
                onPaste: (_) async => const Success(null),
                canPaste: false,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('source-control-tab')));
      await tester.pumpAndSettle();

      final toggle = find.byKey(const ValueKey('source-control-view-toggle'));
      await tester.tap(toggle);
      await tester.pumpAndSettle();
      await tester.tap(toggle);
      await tester.pumpAndSettle();

      expect(reported, [
        SourceControlViewMode.tree,
        SourceControlViewMode.list,
      ]);
    });

    testWidgets('source control honors the configured tree default', (
      tester,
    ) async {
      const changedPath = '/workspace/lib/app/main.dart';

      await tester.pumpWidget(
        TranslationProvider(
          child: ShadcnApp(
            theme: buildTheme(brightness: Brightness.dark),
            home: Scaffold(
              child: FileTreePanel(
                rootPath: '/workspace',
                revision: 1,
                sourceControlViewMode: SourceControlViewMode.tree,
                listChildren: (_) async => const [],
                gitStatusOf: (_) => GitFileStatus.modified,
                onOpenFile: (_) {},
                onOpenDiff: (_) {},
                isGitRepo: true,
                changedPaths: const [changedPath],
                unstagedPaths: const [changedPath],
                onOpenWith: (_) {},
                onCreateInFolder: (_, {command}) {},
                onCreate: (_, _, _) async => const Success(null),
                onRename: (_, _) async => const Success(null),
                onDelete: (_) async => const Success(null),
                onMove: (_, _) async => const Success(null),
                onCopy: (_) {},
                onCut: (_) {},
                onPaste: (_) async => const Success(null),
                canPaste: false,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('source-control-tab')));
      await tester.pumpAndSettle();

      expect(find.text('lib/app'), findsNothing);
      expect(find.text('lib'), findsOneWidget);
      expect(find.text('app'), findsOneWidget);
    });

    for (final multiRoot in [false, true]) {
      testWidgets(
        'source control isolates section expansion (${multiRoot ? 'multi' : 'single'}-root)',
        (tester) async {
          LocaleSettings.setLocale(AppLocale.en);
          await tester.binding.setSurfaceSize(const Size(1000, 1200));
          addTearDown(() => tester.binding.setSurfaceSize(null));
          final root = multiRoot ? '/workspace/repo' : '/workspace';
          final firstPath = '$root/lib/app/main.dart';
          final secondPath = '$root/lib/app/other.dart';
          final addedPath = '$root/lib/app/new.dart';
          const otherRootPath = '/workspace/other/lib/app/main.dart';
          final paths = [firstPath, secondPath, if (multiRoot) otherRootPath];
          var stagedPaths = [...paths];
          var unstagedPaths = [...paths];
          var revision = 1;
          late StateSetter update;
          String? openedDiff;

          await tester.pumpWidget(
            TranslationProvider(
              child: ShadcnApp(
                theme: buildTheme(brightness: Brightness.dark),
                home: Scaffold(
                  child: StatefulBuilder(
                    builder: (context, setHostState) {
                      update = setHostState;
                      return FileTreePanel(
                        rootPath: '/workspace',
                        roots: multiRoot
                            ? const [
                                WorkspaceRoot(
                                  path: '/workspace/repo',
                                  name: 'repo',
                                ),
                                WorkspaceRoot(
                                  path: '/workspace/other',
                                  name: 'other',
                                ),
                              ]
                            : const [],
                        revision: revision,
                        sourceControlViewMode: SourceControlViewMode.tree,
                        listChildren: (_) async => const [],
                        gitStatusOf: (_) => GitFileStatus.modified,
                        onOpenFile: (_) {},
                        onOpenDiff: (path) => openedDiff = path,
                        isGitRepo: true,
                        changedPaths: {
                          ...stagedPaths,
                          ...unstagedPaths,
                        }.toList(),
                        stagedPaths: stagedPaths,
                        unstagedPaths: unstagedPaths,
                        onOpenWith: (_) {},
                        onCreateInFolder: (_, {command}) {},
                        onCreate: (_, _, _) async => const Success(null),
                        onRename: (_, _) async => const Success(null),
                        onDelete: (_) async => const Success(null),
                        onMove: (_, _) async => const Success(null),
                        onCopy: (_) {},
                        onCut: (_) {},
                        onPaste: (_) async => const Success(null),
                        canPaste: false,
                      );
                    },
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          await tester.tap(find.byKey(const ValueKey('source-control-tab')));
          await tester.pumpAndSettle();

          Finder folder(String path) =>
              find.byKey(ValueKey('source-control-folder:$path'));
          Finder file(String path) =>
              find.byKey(ValueKey('source-control-file:$path'));
          expect(file(firstPath), findsNWidgets(2));
          expect(file(secondPath), findsNWidgets(2));

          // Working-tree collapse leaves the identical index subtree visible.
          await tester.tap(folder('$root/lib').last);
          await tester.pumpAndSettle();
          expect(folder('$root/lib/app'), findsOneWidget);
          expect(file(firstPath), findsOneWidget);
          expect(file(secondPath), findsOneWidget);
          if (multiRoot) expect(file(otherRootPath), findsNWidgets(2));

          // Nested index folders also have their own state.
          await tester.tap(folder('$root/lib/app'));
          await tester.pumpAndSettle();
          expect(file(firstPath), findsNothing);
          await tester.tap(folder('$root/lib').last);
          await tester.pumpAndSettle();
          expect(folder('$root/lib/app'), findsNWidgets(2));
          expect(file(firstPath), findsOneWidget);
          expect(file(secondPath), findsOneWidget);

          // Refreshes update files without changing either section's state.
          update(() {
            stagedPaths = [...paths, addedPath];
            unstagedPaths = [...paths, addedPath];
            revision++;
          });
          await tester.pumpAndSettle();
          expect(file(addedPath), findsOneWidget);
          await tester.tap(file(addedPath));
          await tester.pumpAndSettle();
          expect(openedDiff, addedPath);

          // The state owner survives rebuilding the trees in list/tree mode.
          final toggle = find
              .byKey(const ValueKey('source-control-view-toggle'))
              .first;
          await tester.tap(toggle);
          await tester.pumpAndSettle();
          await tester.tap(toggle);
          await tester.pumpAndSettle();
          expect(file(firstPath), findsOneWidget);
          expect(file(addedPath), findsOneWidget);

          // Temporarily removing a section must not discard or transfer its state.
          update(() => stagedPaths = []);
          await tester.pumpAndSettle();
          expect(file(firstPath), findsOneWidget);
          update(() => stagedPaths = [...paths, addedPath]);
          await tester.pumpAndSettle();
          expect(file(firstPath), findsOneWidget);
          await tester.tap(folder('$root/lib/app').first);
          await tester.pumpAndSettle();
          expect(file(firstPath), findsNWidgets(2));
          expect(file(secondPath), findsNWidgets(2));
          expect(file(addedPath), findsNWidgets(2));
          if (multiRoot) expect(file(otherRootPath), findsNWidgets(2));
        },
      );
    }

    testWidgets(
      'each section remembers folder expansion across stage and unstage',
      (tester) async {
        const changedPath = '/workspace/lib/app/main.dart';
        var staged = false;

        await tester.pumpWidget(
          TranslationProvider(
            child: ShadcnApp(
              theme: buildTheme(brightness: Brightness.dark),
              home: Scaffold(
                child: StatefulBuilder(
                  builder: (context, setHostState) => FileTreePanel(
                    rootPath: '/workspace',
                    revision: 1,
                    listChildren: (_) async => const [],
                    gitStatusOf: (_) =>
                        staged ? GitFileStatus.staged : GitFileStatus.modified,
                    onOpenFile: (_) {},
                    onOpenDiff: (_) {},
                    isGitRepo: true,
                    changedPaths: const [changedPath],
                    stagedPaths: staged ? const [changedPath] : const [],
                    unstagedPaths: staged ? const [] : const [changedPath],
                    onStageFiles: (_) async {
                      setHostState(() => staged = true);
                      return null;
                    },
                    onUnstageFiles: (_) async {
                      setHostState(() => staged = false);
                      return null;
                    },
                    onOpenWith: (_) {},
                    onCreateInFolder: (_, {command}) {},
                    onCreate: (_, _, _) async => const Success(null),
                    onRename: (_, _) async => const Success(null),
                    onDelete: (_) async => const Success(null),
                    onMove: (_, _) async => const Success(null),
                    onCopy: (_) {},
                    onCut: (_) {},
                    onPaste: (_) async => const Success(null),
                    canPaste: false,
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('source-control-tab')));
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const ValueKey('source-control-view-toggle')),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('lib'));
        await tester.pumpAndSettle();
        expect(find.text('app'), findsNothing);

        final folder = find.byKey(
          const ValueKey('source-control-folder:/workspace/lib'),
        );
        final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
        await mouse.addPointer(location: tester.getCenter(folder));
        await mouse.moveTo(tester.getCenter(folder));
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const ValueKey('toggle-stage-folder:/workspace/lib')),
        );
        await tester.pumpAndSettle();
        expect(find.text('STAGED CHANGES (1)'), findsOneWidget);
        expect(find.text('app'), findsOneWidget);

        await mouse.moveTo(Offset.zero);
        await mouse.moveTo(tester.getCenter(folder));
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const ValueKey('toggle-stage-folder:/workspace/lib')),
        );
        await tester.pumpAndSettle();
        expect(find.text('CHANGES (1)'), findsOneWidget);
        expect(find.text('app'), findsNothing);
      },
    );

    testWidgets(
      'staged automation action follows amend picker and shows loading',
      (tester) async {
        const changedPath = '/workspace/lib/app/main.dart';
        final generation =
            Completer<Result<GeneratedCommitMessage, AutomationError>>();

        await tester.pumpWidget(
          TranslationProvider(
            child: ShadcnApp(
              theme: buildTheme(brightness: Brightness.dark),
              home: Scaffold(
                child: FileTreePanel(
                  rootPath: '/workspace',
                  revision: 1,
                  listChildren: (_) async => const [],
                  gitStatusOf: (_) => GitFileStatus.staged,
                  onOpenFile: (_) {},
                  onOpenDiff: (_) {},
                  isGitRepo: true,
                  changedPaths: const [changedPath],
                  stagedPaths: const [changedPath],
                  onGenerateStagedCommitMessage: () => generation.future,
                  onOpenWith: (_) {},
                  onCreateInFolder: (_, {command}) {},
                  onCreate: (_, _, _) async => const Success(null),
                  onRename: (_, _) async => const Success(null),
                  onDelete: (_) async => const Success(null),
                  onMove: (_, _) async => const Success(null),
                  onCopy: (_) {},
                  onCut: (_) {},
                  onPaste: (_) async => const Success(null),
                  canPaste: false,
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('source-control-tab')));
        await tester.pumpAndSettle();

        final picker = find.byKey(const ValueKey('amend-commit-picker'));
        final generate = find.byKey(
          const ValueKey('generate-staged-commit-message'),
        );
        final toolbar = tester.widget<Row>(
          find.byKey(const ValueKey('commit-composer-toolbar')),
        );
        expect(toolbar.mainAxisAlignment, MainAxisAlignment.spaceBetween);
        expect(
          tester.getTopRight(picker).dx,
          lessThan(tester.getTopLeft(generate).dx),
        );
        expect(find.text('Generate commit message'), findsNothing);
        expect(
          find.descendant(
            of: generate,
            matching: find.byIcon(Icons.auto_awesome),
          ),
          findsOneWidget,
        );

        await tester.tap(generate);
        await tester.pump();

        expect(
          find.descendant(
            of: generate,
            matching: find.byType(CircularProgressIndicator),
          ),
          findsOneWidget,
        );

        generation.complete(
          const Success(
            GeneratedCommitMessage(message: 'feat: generated message'),
          ),
        );
        await tester.pumpAndSettle();
        expect(
          find.descendant(
            of: generate,
            matching: find.byIcon(Icons.auto_awesome),
          ),
          findsOneWidget,
        );
      },
    );

    testWidgets('amend disables generate and explains why in the tooltip', (
      tester,
    ) async {
      const changedPath = '/workspace/lib/app/main.dart';

      await tester.pumpWidget(
        TranslationProvider(
          child: ShadcnApp(
            theme: buildTheme(brightness: Brightness.dark),
            home: Scaffold(
              child: FileTreePanel(
                rootPath: '/workspace',
                revision: 1,
                listChildren: (_) async => const [],
                gitStatusOf: (_) => GitFileStatus.staged,
                onOpenFile: (_) {},
                onOpenDiff: (_) {},
                isGitRepo: true,
                changedPaths: const [changedPath],
                stagedPaths: const [changedPath],
                commitMessageGeneratorLabel: 'Claude Code',
                onGenerateStagedCommitMessage: () async => const Success(
                  GeneratedCommitMessage(message: 'feat: unused'),
                ),
                onLoadCommits: () async => const [
                  GitCommit(
                    hash: 'abc1234',
                    subject: 'feat: prior',
                    message: 'feat: prior',
                  ),
                ],
                onOpenWith: (_) {},
                onCreateInFolder: (_, {command}) {},
                onCreate: (_, _, _) async => const Success(null),
                onRename: (_, _) async => const Success(null),
                onDelete: (_) async => const Success(null),
                onMove: (_, _) async => const Success(null),
                onCopy: (_) {},
                onCut: (_) {},
                onPaste: (_) async => const Success(null),
                canPaste: false,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('source-control-tab')));
      await tester.pumpAndSettle();

      final generate = find.byKey(
        const ValueKey('generate-staged-commit-message'),
      );
      final tooltipBefore = tester.widget<AppTooltip>(
        find.ancestor(of: generate, matching: find.byType(AppTooltip)),
      );
      expect(tooltipBefore.message, 'Generate with Claude Code');

      await tester.tap(find.byType(Checkbox).first);
      await tester.pumpAndSettle();

      final tooltipAfter = tester.widget<AppTooltip>(
        find.ancestor(of: generate, matching: find.byType(AppTooltip)),
      );
      expect(tooltipAfter.message, 'Unavailable while amending a commit');
      expect(tester.widget<IconButton>(generate).onPressed, isNull);
    });

    testWidgets(
      'soft validation warning fills the draft instead of failing hard',
      (tester) async {
        const changedPath = '/workspace/lib/app/main.dart';

        await tester.pumpWidget(
          TranslationProvider(
            child: ShadcnApp(
              theme: buildTheme(brightness: Brightness.dark),
              home: Scaffold(
                child: FileTreePanel(
                  rootPath: '/workspace',
                  revision: 1,
                  listChildren: (_) async => const [],
                  gitStatusOf: (_) => GitFileStatus.staged,
                  onOpenFile: (_) {},
                  onOpenDiff: (_) {},
                  isGitRepo: true,
                  changedPaths: const [changedPath],
                  stagedPaths: const [changedPath],
                  onGenerateStagedCommitMessage: () async => const Success(
                    GeneratedCommitMessage(
                      message: 'fix: ends with a period.',
                      warning:
                          'The generated commit subject must not end with a period.',
                    ),
                  ),
                  onOpenWith: (_) {},
                  onCreateInFolder: (_, {command}) {},
                  onCreate: (_, _, _) async => const Success(null),
                  onRename: (_, _) async => const Success(null),
                  onDelete: (_) async => const Success(null),
                  onMove: (_, _) async => const Success(null),
                  onCopy: (_) {},
                  onCut: (_) {},
                  onPaste: (_) async => const Success(null),
                  canPaste: false,
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('source-control-tab')));
        await tester.pumpAndSettle();

        await tester.tap(
          find.byKey(const ValueKey('generate-staged-commit-message')),
        );
        await tester.pumpAndSettle();

        expect(find.text('fix: ends with a period.'), findsOneWidget);
        expect(
          find.text('The generated commit subject must not end with a period.'),
          findsOneWidget,
        );
      },
    );
  });
}
