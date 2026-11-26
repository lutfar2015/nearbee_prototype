import 'dart:convert';
import 'dart:io';

String dartValue(Object value) {
  if (value is String && value.startsWith('#')) {
    final hex = value.substring(1);
    final argb = hex.length == 8
        ? '${hex.substring(6)}${hex.substring(0, 6)}'
        : 'FF$hex';
    return 'Color(0x${argb.toUpperCase()})';
  }
  if (value is String) return "'${value.replaceAll("'", r"\'")}'";
  if (value is num) return value.toString();
  throw FormatException('Unsupported token value: $value');
}

String colorMap(Map<String, dynamic> values) => values.entries
    .map((entry) => "    '${entry.key}': ${dartValue(entry.value)},")
    .join('\n');

String scalarMap(String name, Map<String, dynamic> values) =>
    '''
  static const $name = <String, double>{
${values.entries.map((entry) => "    '${entry.key}': ${entry.value},").join('\n')}
  };
''';

String curvesMap(Map<String, dynamic> values) =>
    '''
  static const curves = <String, List<double>>{
${values.entries.map((entry) => "    '${entry.key}': <double>[${(entry.value as List<dynamic>).join(', ')}],").join('\n')}
  };
''';

String generateSource() {
  final tokens = jsonDecode(
    File('design_tokens.json').readAsStringSync(),
  ) as Map<String, dynamic>;
  final colors = tokens['colors'] as Map<String, dynamic>;
  final dark = colors['dark'] as Map<String, dynamic>;
  final light = colors['light'] as Map<String, dynamic>;
  final typography = tokens['typography'] as Map<String, dynamic>;
  return '''
// Generated from design_tokens.json by `dart run tool/generate_theme.dart`.
import 'package:material_ui/material_ui.dart';

abstract final class NbTokenData {
  static const darkColors = <String, Color>{
${colorMap(dark)}
  };
  static const lightColors = <String, Color>{
${colorMap(light)}
  };
${scalarMap('spacing', tokens['spacing'] as Map<String, dynamic>)}
${scalarMap('radii', tokens['radii'] as Map<String, dynamic>)}
  static const motion = <String, double>{
${(tokens['motion'] as Map<String, dynamic>).entries.where((entry) => entry.value is num).map((entry) => "    '${entry.key}': ${entry.value},").join('\n')}
  };
${curvesMap((tokens['motion'] as Map<String, dynamic>)['curves'] as Map<String, dynamic>)}
${scalarMap('spring', (tokens['motion'] as Map<String, dynamic>)['spring'] as Map<String, dynamic>)}
  static const typography = <String, Map<String, Object>>{
${typography.entries.map((entry) => "    '${entry.key}': <String, Object>{${(entry.value as Map<String, dynamic>).entries.map((field) => "'${field.key}': ${dartValue(field.value)}").join(', ')}},").join('\n')}
  };
}
''';
}

void main() {
  final output = File('lib/core/theme/generated_tokens.dart');
  output.parent.createSync(recursive: true);
  output.writeAsStringSync(generateSource());
}
