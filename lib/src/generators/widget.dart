import '../generated_file.dart';
import '../naming.dart';

/// Generates a null-safe Flutter widget (Stateless or Stateful) following the
/// standard Flutter style guide.
GeneratedFile generateWidget(String name, {bool stateful = false}) {
  final className = toPascalCase(name);
  final fileName = '${toSnakeCase(name)}.dart';
  final code = stateful ? _stateful(className) : _stateless(className);
  return GeneratedFile(fileName, code);
}

String _stateless(String className) => '''
import 'package:flutter/material.dart';

class $className extends StatelessWidget {
  const $className({super.key});

  @override
  Widget build(BuildContext context) {
    return const SizedBox.shrink();
  }
}
''';

String _stateful(String className) => '''
import 'package:flutter/material.dart';

class $className extends StatefulWidget {
  const $className({super.key});

  @override
  State<$className> createState() => _${className}State();
}

class _${className}State extends State<$className> {
  @override
  Widget build(BuildContext context) {
    return const SizedBox.shrink();
  }
}
''';
