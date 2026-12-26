/// Naming helpers for Dart/Flutter code generation.
///
/// They accept input in snake_case, kebab-case, space-separated, PascalCase or
/// camelCase and normalize it to the requested convention.
library;

final _camelBoundary = RegExp(r'([a-z0-9])([A-Z])');
final _separators = RegExp(r'[_\-]+');
final _whitespace = RegExp(r'\s+');

/// Splits an identifier of any common style into lowercase word tokens.
List<String> tokenize(String input) {
  final spaced = input
      .replaceAllMapped(_camelBoundary, (m) => '${m[1]} ${m[2]}')
      .replaceAll(_separators, ' ')
      .trim();
  if (spaced.isEmpty) return const [];
  return spaced
      .split(_whitespace)
      .where((w) => w.isNotEmpty)
      .map((w) => w.toLowerCase())
      .toList();
}

/// `my_cool widget` -> `MyCoolWidget`
String toPascalCase(String input) => tokenize(input)
    .map((w) => '${w[0].toUpperCase()}${w.substring(1)}')
    .join();

/// `MyCoolWidget` -> `myCoolWidget`
String toCamelCase(String input) {
  final pascal = toPascalCase(input);
  if (pascal.isEmpty) return '';
  return '${pascal[0].toLowerCase()}${pascal.substring(1)}';
}

/// `MyCoolWidget` -> `my_cool_widget` (Dart file-name convention)
String toSnakeCase(String input) => tokenize(input).join('_');
