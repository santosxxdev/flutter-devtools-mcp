import 'dart:io';

import 'package:flutter_devtools_mcp/flutter_devtools_mcp.dart';
import 'package:mcp_dart/mcp_dart.dart';

Future<void> main() async {
  final server = buildServer();
  // Logs must go to stderr; stdout is reserved for the MCP protocol.
  stderr.writeln('flutter-devtools MCP server running on stdio');
  await server.connect(StdioServerTransport());
}
