/// Codifica os dados sem interpretar separadores vindos de uma variável.
/// Mantém escapes válidos e placeholders pendentes para o diagnóstico do runner.
abstract final class HttpEncoding {
  static final _protected = RegExp(r'%[0-9a-fA-F]{2}|\{\{\s*[^{}\s]+\s*\}\}');
  static final _arraySyntax = RegExp(r'[\[\]]');
  static final _pathSyntax = RegExp(r"[/:@!$&'()*+,;=\[\]]");
  static String _encode(String value, {bool form = false}) =>
      value.splitMapJoin(
        _protected,
        onNonMatch: (part) => form
            ? Uri.encodeQueryComponent(part)
            : Uri.encodeQueryComponent(part).replaceAll('+', '%20'),
      );

  static String _pairs(String text, bool form) {
    // Um + literal na fonte já representa um espaço. Nas variáveis ele é dado.
    String field(String value) =>
        value.split('+').map((part) => _encode(part, form: form)).join('+');
    String key(String value) => form
        ? field(value)
        : value.splitMapJoin(_arraySyntax, onNonMatch: field);
    return text
        .split('&')
        .map((pair) {
          final i = pair.indexOf('=');
          if (i < 0) return key(pair);
          return '${key(pair.substring(0, i))}=${field(pair.substring(i + 1))}';
        })
        .join('&');
  }

  static String form(
    String template,
    RegExp token,
    String Function(String) resolve,
  ) {
    final lines = template
        .split('\n')
        .map((line) => line.trim())
        .where((line) => line.isNotEmpty);
    final buffer = StringBuffer();
    var separator = false;
    for (final line in lines) {
      if (separator && !line.startsWith('&')) buffer.write('&');
      buffer.write(line);
      separator = !line.endsWith('&');
    }
    return _pairs(
      buffer.toString(),
      true,
    ).replaceAllMapped(token, (m) => _encode(resolve(m[0]!), form: true));
  }

  static String url(
    String template,
    RegExp token,
    String Function(String) resolve,
  ) {
    // Uma variável inicial pode fornecer a URL inteira, incluindo o esquema.
    final expanded = template.replaceAllMapped(token, (m) {
      final value = resolve(m[0]!);
      return m.start == 0 || template.substring(0, m.start).endsWith('://')
          ? value
          : _encode(value);
    });
    final hash = expanded.indexOf('#');
    final main = hash < 0 ? expanded : expanded.substring(0, hash);
    final query = main.indexOf('?');
    final path = query < 0 ? main : main.substring(0, query);
    return path.splitMapJoin(_pathSyntax, onNonMatch: _encode) +
        (query < 0 ? '' : '?${_pairs(main.substring(query + 1), false)}') +
        (hash < 0 ? '' : '#${_encode(expanded.substring(hash + 1))}');
  }
}
