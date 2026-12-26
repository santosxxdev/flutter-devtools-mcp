import 'dart:io';

import 'package:mcp_dart/mcp_dart.dart';

import 'analyzers/project.dart';
import 'analyzers/pubspec.dart';
import 'generated_file.dart';
import 'generators/cubit.dart';
import 'generators/model.dart';
import 'generators/widget.dart';

/// Formats one or more generated Dart files into a single text block.
String renderFiles(List<GeneratedFile> files) =>
    files.map((f) => '// ${f.fileName}\n```dart\n${f.code}```').join('\n\n');

/// Builds the MCP server and registers the Flutter-aware tools.
McpServer buildServer() {
  final server = McpServer(
    const Implementation(name: 'flutter-devtools', version: '1.0.0'),
    options: const McpServerOptions(
      capabilities: ServerCapabilities(tools: ServerCapabilitiesTools()),
    ),
  );

  server.registerTool(
    'generate_widget',
    description: 'Generate a null-safe Flutter widget (Stateless or Stateful). '
        'Returns the Dart source and a suggested snake_case file name.',
    inputSchema: JsonSchema.object(
      properties: {
        'name': JsonSchema.string(
          description: "Widget name, any case (e.g. 'profile card').",
        ),
        'stateful': JsonSchema.boolean(
          description: 'Generate a StatefulWidget instead of StatelessWidget.',
        ),
      },
      required: ['name'],
    ),
    callback: (args, extra) async {
      final name = (args['name'] ?? '') as String;
      final stateful = args['stateful'] == true;
      final file = generateWidget(name, stateful: stateful);
      return CallToolResult.fromContent([TextContent(text: renderFiles([file]))]);
    },
  );

  server.registerTool(
    'generate_cubit',
    description: 'Generate a flutter_bloc Cubit plus an Equatable state class '
        'with a status enum and copyWith. Returns two files (cubit + state).',
    inputSchema: JsonSchema.object(
      properties: {
        'name': JsonSchema.string(
          description: "Feature/Cubit name, any case (e.g. 'auth').",
        ),
      },
      required: ['name'],
    ),
    callback: (args, extra) async {
      final name = (args['name'] ?? '') as String;
      final files = generateCubit(name);
      return CallToolResult.fromContent([TextContent(text: renderFiles(files))]);
    },
  );

  server.registerTool(
    'generate_model',
    description: 'Generate an immutable Dart data class with a const '
        'constructor, fromJson/toJson, copyWith, and Equatable props. Supports '
        'String, int, double, bool, DateTime and List<T> field types.',
    inputSchema: JsonSchema.object(
      properties: {
        'name': JsonSchema.string(
          description: "Model/class name (e.g. 'user profile').",
        ),
        'fields': JsonSchema.array(
          description: "The model's fields.",
          items: JsonSchema.object(
            properties: {
              'name': JsonSchema.string(description: 'Field name.'),
              'type': JsonSchema.string(
                description:
                    'Dart type: String, int, double, bool, DateTime, List<String>...',
              ),
              'nullable': JsonSchema.boolean(
                description: 'Whether the field is nullable.',
              ),
            },
            required: ['name', 'type'],
          ),
        ),
      },
      required: ['name', 'fields'],
    ),
    callback: (args, extra) async {
      final name = (args['name'] ?? '') as String;
      final rawFields = (args['fields'] as List?) ?? const [];
      final fields = rawFields.map((e) {
        final m = e as Map;
        return ModelField(
          name: (m['name'] ?? '') as String,
          type: (m['type'] ?? 'dynamic') as String,
          nullable: m['nullable'] == true,
        );
      }).toList();
      final file = generateModel(name, fields);
      return CallToolResult.fromContent([TextContent(text: renderFiles([file]))]);
    },
  );

  server.registerTool(
    'analyze_pubspec',
    description: 'Parse a pubspec.yaml and summarize package metadata, SDK '
        'constraints, and dependencies. Provide either content (raw YAML) or path.',
    inputSchema: JsonSchema.object(
      properties: {
        'path': JsonSchema.string(
          description: 'Path to pubspec.yaml. Defaults to ./pubspec.yaml.',
        ),
        'content': JsonSchema.string(
          description: 'Raw pubspec.yaml content (takes precedence over path).',
        ),
      },
    ),
    callback: (args, extra) async {
      try {
        final content = args['content'] as String?;
        final path = (args['path'] as String?) ?? 'pubspec.yaml';
        final yaml = content ?? await File(path).readAsString();
        final summary = analyzePubspec(yaml);
        return CallToolResult.fromContent(
            [TextContent(text: formatPubspecSummary(summary))]);
      } catch (e) {
        return CallToolResult.fromContent(
            [TextContent(text: 'Failed to analyze pubspec: $e')]);
      }
    },
  );

  server.registerTool(
    'summarize_project',
    description: "Walk a Flutter project's lib/ directory and report the Dart "
        'file count per layer plus detected architecture patterns (Clean '
        'Architecture, feature-first, Bloc/Cubit).',
    inputSchema: JsonSchema.object(
      properties: {
        'path': JsonSchema.string(
          description:
              'Path to the project root. Defaults to the current directory.',
        ),
      },
    ),
    callback: (args, extra) async {
      try {
        final root = (args['path'] as String?) ?? '.';
        final summary = await summarizeProject(root);
        return CallToolResult.fromContent(
            [TextContent(text: formatProjectSummary(summary))]);
      } catch (e) {
        return CallToolResult.fromContent(
            [TextContent(text: 'Failed to summarize project: $e')]);
      }
    },
  );

  return server;
}
