/// Normaliza SGR bold para o peso base antes de o VT chegar ao `flterm`.
///
/// O renderer do `flterm` 0.0.4 fixa SGR 1 em `FontWeight.bold` (700), sem um
/// knob separado para o peso de destaque. No rasterizador do Flutter esse peso
/// fica perceptivelmente mais forte que no Ghostty nativo. SGR 22 mantém cor e
/// demais atributos, mas volta ao peso regular configurado no tema.
final class GhosttySgrWeightNormalizer {
  String _pending = '';

  String add(String chunk) {
    if (chunk.isEmpty) return '';
    final input = _pending.isEmpty ? chunk : '$_pending$chunk';
    _pending = '';
    StringBuffer? output;
    var scanFrom = 0;
    var unwritten = 0;
    var completeThrough = input.length;

    while (scanFrom < input.length) {
      final escape = input.indexOf('\x1b', scanFrom);
      if (escape == -1) break;
      if (escape + 1 == input.length) {
        completeThrough = escape;
        break;
      }
      scanFrom = escape + 1;
      if (input.codeUnitAt(scanFrom) != 0x5b) continue;

      var end = escape + 2;
      while (end < input.length) {
        final code = input.codeUnitAt(end);
        if (code >= 0x40 && code <= 0x7e) break;
        end++;
      }
      if (end == input.length) {
        completeThrough = escape;
        break;
      }

      if (input.codeUnitAt(end) == 0x6d) {
        var parameterStart = escape + 2;
        for (var i = parameterStart; i <= end; i++) {
          if (i != end && input.codeUnitAt(i) != 0x3b) continue;
          if (i == parameterStart + 1 &&
              input.codeUnitAt(parameterStart) == 0x31) {
            output ??= StringBuffer();
            output
              ..write(input.substring(unwritten, parameterStart))
              ..write('22');
            unwritten = i;
          }
          parameterStart = i + 1;
        }
      }
      scanFrom = end + 1;
    }

    if (completeThrough < input.length) {
      _pending = input.substring(completeThrough);
    }
    if (output == null && completeThrough == input.length) return input;
    final suffix = input.substring(unwritten, completeThrough);
    return output == null ? suffix : (output..write(suffix)).toString();
  }
}
