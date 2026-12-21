import 'package:cockpit/app/cockpit/domain/entities/cyq_document.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('parse lê frontmatter e corpo; round-trip estável', () {
    const src = '// db: graph\n// params: {"min": 30}\n\nMATCH (n) RETURN n;\n';
    final d = CyqDocument.parse(src);
    expect(d.db, 'graph');
    expect(d.params, '{"min": 30}');
    expect(d.cypher, 'MATCH (n) RETURN n;\n');
    expect(CyqDocument.parse(d.serialize()), d);
  });

  test('comentário comum já é corpo; sem frontmatter serializa só o corpo', () {
    final d = CyqDocument.parse('// nota\nMATCH (n) RETURN n');
    expect(d.db, isNull);
    expect(d.cypher, '// nota\nMATCH (n) RETURN n');
    expect(d.serialize(), '// nota\nMATCH (n) RETURN n');
  });
}
