import 'package:yaml/yaml.dart';

class DependencyInfo {
  const DependencyInfo(this.name, this.constraint);
  final String name;

  /// Human-readable version/source, e.g. `^1.2.0`, `sdk: flutter`, `git`.
  final String constraint;
}

class PubspecSummary {
  const PubspecSummary({
    this.name,
    this.description,
    this.version,
    this.sdkConstraint,
    this.flutterConstraint,
    required this.dependencies,
    required this.devDependencies,
    required this.usesMaterialDesign,
    required this.assetCount,
  });

  final String? name;
  final String? description;
  final String? version;
  final String? sdkConstraint;
  final String? flutterConstraint;
  final List<DependencyInfo> dependencies;
  final List<DependencyInfo> devDependencies;
  final bool usesMaterialDesign;
  final int assetCount;
}

String _describeValue(dynamic value) {
  if (value == null) return 'any';
  if (value is String) return value;
  if (value is Map) {
    if (value.containsKey('sdk')) return 'sdk: ${value['sdk']}';
    if (value.containsKey('git')) return 'git dependency';
    if (value.containsKey('path')) return 'path: ${value['path']}';
    if (value.containsKey('version')) return '${value['version']}';
    return 'hosted';
  }
  return value.toString();
}

List<DependencyInfo> _toDeps(dynamic section) {
  if (section is! Map) return const [];
  return section.entries
      .map((e) => DependencyInfo(e.key.toString(), _describeValue(e.value)))
      .toList();
}

String? _str(dynamic v) => v?.toString();

/// Parses pubspec.yaml content into a structured summary.
PubspecSummary analyzePubspec(String content) {
  final doc = loadYaml(content);
  if (doc is! Map) {
    throw const FormatException('pubspec.yaml is empty or not valid YAML.');
  }

  final environment = doc['environment'];
  final flutter = doc['flutter'];
  final assets = (flutter is Map && flutter['assets'] is List)
      ? (flutter['assets'] as List)
      : const [];

  return PubspecSummary(
    name: _str(doc['name']),
    description: _str(doc['description']),
    version: _str(doc['version']),
    sdkConstraint: environment is Map ? _str(environment['sdk']) : null,
    flutterConstraint: environment is Map ? _str(environment['flutter']) : null,
    dependencies: _toDeps(doc['dependencies']),
    devDependencies: _toDeps(doc['dev_dependencies']),
    usesMaterialDesign: flutter is Map && flutter['uses-material-design'] == true,
    assetCount: assets.length,
  );
}

/// Renders a [PubspecSummary] as human-readable Markdown.
String formatPubspecSummary(PubspecSummary s) {
  final lines = <String>[];
  lines.add('# ${s.name ?? '(unnamed package)'}');
  if (s.description != null) lines.add('\n${s.description}');
  lines.add('');
  lines.add('- Version: ${s.version ?? '-'}');
  lines.add('- Dart SDK: ${s.sdkConstraint ?? '-'}');
  if (s.flutterConstraint != null) lines.add('- Flutter: ${s.flutterConstraint}');
  lines.add('- Material design: ${s.usesMaterialDesign ? 'yes' : 'no'}');
  lines.add('- Declared assets: ${s.assetCount}');

  lines.add('\n## Dependencies (${s.dependencies.length})');
  for (final d in s.dependencies) {
    lines.add('- `${d.name}`: ${d.constraint}');
  }

  lines.add('\n## Dev dependencies (${s.devDependencies.length})');
  for (final d in s.devDependencies) {
    lines.add('- `${d.name}`: ${d.constraint}');
  }

  return lines.join('\n');
}
