import 'dart:io';

class ProjectSummary {
  const ProjectSummary({
    required this.totalDartFiles,
    required this.byLayer,
    required this.detected,
  });

  final int totalDartFiles;

  /// Count of .dart files grouped by the first folder under `lib/`.
  final Map<String, int> byLayer;

  /// Architecture hints detected from folder names.
  final List<String> detected;
}

const _knownLayers = <String, String>{
  'presentation': 'Presentation layer (UI)',
  'data': 'Data layer (repositories / datasources)',
  'domain': 'Domain layer (entities / use-cases)',
  'core': 'Core / shared utilities',
  'features': 'Feature-first modularization',
  'widgets': 'Shared widgets',
  'cubit': 'Cubit state management',
  'bloc': 'Bloc state management',
};

/// Pure classifier: given paths relative to `lib/` (using `/` separators),
/// counts files per top-level folder and infers architecture hints. Separated
/// from disk I/O so it can be unit-tested.
ProjectSummary classifyLibFiles(List<String> relPaths) {
  final dartFiles = relPaths.where((p) => p.endsWith('.dart')).toList();
  final byLayer = <String, int>{};
  final seenFolders = <String>{};

  for (final p in dartFiles) {
    final parts = p.split('/').where((s) => s.isNotEmpty).toList();
    final top = parts.length > 1 ? parts.first : '(root)';
    byLayer[top] = (byLayer[top] ?? 0) + 1;
    for (final part in parts.sublist(0, parts.length - 1)) {
      seenFolders.add(part.toLowerCase());
    }
  }

  final detected = <String>[];
  _knownLayers.forEach((folder, label) {
    if (seenFolders.contains(folder)) detected.add(label);
  });

  return ProjectSummary(
    totalDartFiles: dartFiles.length,
    byLayer: byLayer,
    detected: detected,
  );
}

/// Walks `<projectRoot>/lib` and classifies its Dart files.
Future<ProjectSummary> summarizeProject(String projectRoot) async {
  final libDir = Directory('$projectRoot/lib');
  if (!libDir.existsSync()) {
    throw FileSystemException("No 'lib/' directory found", libDir.path);
  }

  final rel = <String>[];
  final base = libDir.path.replaceAll('\\', '/');
  await for (final entity in libDir.list(recursive: true, followLinks: false)) {
    if (entity is File) {
      var p = entity.path.replaceAll('\\', '/');
      if (p.startsWith('$base/')) p = p.substring(base.length + 1);
      rel.add(p);
    }
  }

  if (rel.isEmpty) {
    throw FileSystemException(
        "No 'lib/' directory with Dart files found", projectRoot);
  }
  return classifyLibFiles(rel);
}

/// Renders a [ProjectSummary] as Markdown.
String formatProjectSummary(ProjectSummary s) {
  final lines = <String>[];
  lines.add('# Project structure');
  lines.add('\nTotal Dart files in `lib/`: ${s.totalDartFiles}');

  lines.add('\n## Files by layer');
  final sorted = s.byLayer.entries.toList()
    ..sort((a, b) => b.value.compareTo(a.value));
  for (final e in sorted) {
    lines.add('- `lib/${e.key}/`: ${e.value}');
  }

  lines.add('\n## Detected patterns');
  if (s.detected.isEmpty) {
    lines.add('- (no well-known layer folders detected)');
  } else {
    for (final d in s.detected) {
      lines.add('- $d');
    }
  }

  return lines.join('\n');
}
