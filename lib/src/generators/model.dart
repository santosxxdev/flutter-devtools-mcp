import '../generated_file.dart';
import '../naming.dart';

/// A field in a generated data model.
class ModelField {
  const ModelField({required this.name, required this.type, this.nullable = false});

  final String name;

  /// A Dart type such as `String`, `int`, `double`, `bool`, `DateTime`, or
  /// `List<String>`.
  final String type;
  final bool nullable;
}

class _Field {
  _Field(this.name, this.rawName, this.type, this.nullable);
  final String name;
  final String rawName;
  final String type;
  final bool nullable;
}

/// Generates an immutable Dart data class with a const constructor,
/// `fromJson`/`toJson`, `copyWith`, and Equatable `props`.
GeneratedFile generateModel(String name, List<ModelField> fields) {
  final className = toPascalCase(name);
  final fileName = '${toSnakeCase(name)}.dart';

  final normalized = fields
      .map((f) => _Field(toCamelCase(f.name), f.name, f.type.trim(), f.nullable))
      .toList();

  final ctorParams = normalized
      .map((f) => '    ${f.nullable ? '' : 'required '}this.${f.name},')
      .join('\n');

  final declarations = normalized
      .map((f) => '  final ${f.type}${f.nullable ? '?' : ''} ${f.name};')
      .join('\n');

  final fromJson = normalized
      .map((f) =>
          "        ${f.name}: ${_fromJsonExpr(f.type, "json['${f.rawName}']", f.nullable)},")
      .join('\n');

  final toJson = normalized
      .map((f) => "        '${f.rawName}': ${_toJsonExpr(f.type, f.name, f.nullable)},")
      .join('\n');

  final copyParams =
      normalized.map((f) => '    ${f.type}? ${f.name},').join('\n');

  final copyAssigns = normalized
      .map((f) => '      ${f.name}: ${f.name} ?? this.${f.name},')
      .join('\n');

  final props = normalized.map((f) => f.name).join(', ');

  final code = '''
import 'package:equatable/equatable.dart';

class $className extends Equatable {
  const $className({
$ctorParams
  });

$declarations

  factory $className.fromJson(Map<String, dynamic> json) => $className(
$fromJson
      );

  Map<String, dynamic> toJson() => {
$toJson
      };

  $className copyWith({
$copyParams
  }) {
    return $className(
$copyAssigns
    );
  }

  @override
  List<Object?> get props => [$props];
}
''';

  return GeneratedFile(fileName, code);
}

String? _listElementType(String type) {
  final match = RegExp(r'^List<(.+)>$').firstMatch(type);
  return match?.group(1)?.trim();
}

String _fromJsonExpr(String type, String accessor, bool nullable) {
  final element = _listElementType(type);
  if (element != null) {
    final mapped =
        '($accessor as List<dynamic>).map((e) => ${_fromJsonScalar(element, 'e')}).toList()';
    return nullable ? '$accessor == null ? null : $mapped' : mapped;
  }
  if (type == 'DateTime') {
    final parse = 'DateTime.parse($accessor as String)';
    return nullable ? '$accessor == null ? null : $parse' : parse;
  }
  if (type == 'double') {
    final d = '($accessor as num).toDouble()';
    return nullable ? '$accessor == null ? null : $d' : d;
  }
  return '$accessor as $type${nullable ? '?' : ''}';
}

String _fromJsonScalar(String type, String accessor) {
  if (type == 'DateTime') return 'DateTime.parse($accessor as String)';
  if (type == 'double') return '($accessor as num).toDouble()';
  return '$accessor as $type';
}

String _toJsonExpr(String type, String field, bool nullable) {
  final element = _listElementType(type);
  if (element == 'DateTime') {
    return '$field${nullable ? '?' : ''}.map((e) => e.toIso8601String()).toList()';
  }
  if (element != null) return field;
  if (type == 'DateTime') {
    return nullable ? '$field?.toIso8601String()' : '$field.toIso8601String()';
  }
  return field;
}
