import 'package:cockpit/app/core/ui/themes/themes.dart';
import 'package:cockpit/app/core/ui/widgets/code_highlight.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';

void main() {
  testWidgets(
    'gramática cypher pinta frontmatter, keywords, labels, params e funções',
    (tester) async {
      const source =
          '// db: graph\n'
          '/* bloco */\n'
          'MATCH (p:Person)-[r:FOLLOWS]->(o:`Big Co`)\n'
          'WHERE p.name = \$name AND p.age > 30 AND o.active = true\n'
          "RETURN count(r) AS n, 'x' LIMIT 10\n";
      TextSpan? span;
      await tester.pumpWidget(
        ShadcnApp(
          theme: buildTheme(brightness: Brightness.dark),
          home: Builder(
            builder: (context) {
              span = buildCodeSpan(
                context,
                source: source,
                language: 'cyq',
                baseStyle: const TextStyle(),
              );
              return const SizedBox();
            },
          ),
        ),
      );

      expect(span, isNotNull);
      final colored = <String>[];
      final full = StringBuffer();
      span!.visitChildren((v) {
        final s = v as TextSpan;
        full.write(s.text);
        if (s.style?.color != null) colored.add(s.text!);
        return true;
      });
      expect(full.toString(), source);
      expect(colored, contains('// db: graph')); // frontmatter = comentário
      expect(colored, contains('/* bloco */'));
      expect(colored, contains('MATCH'));
      expect(colored, contains('RETURN'));
      expect(colored, contains(':Person')); // label
      expect(colored, contains(':FOLLOWS')); // tipo de relacionamento
      expect(colored, contains(':`Big Co`')); // label com crase
      expect(colored, contains('\$name')); // parâmetro
      expect(colored, contains('count')); // função
      expect(colored, contains('true')); // literal
      expect(colored, contains('30')); // número
      expect(colored, contains("'x'")); // string
      // `name` dentro de `p.name` não é keyword nem label.
      expect(colored, isNot(contains('name')));
    },
  );
}
