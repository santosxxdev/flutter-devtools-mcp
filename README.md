# Flutter DevTools MCP Server

An MCP (Model Context Protocol) server written in Dart. It gives MCP-compatible
AI assistants a set of Flutter-aware tools so they can scaffold widgets, Cubits
and data models, and inspect a project's `pubspec.yaml` and structure in a
deterministic way instead of hand-writing boilerplate differently every time.

It is built on `mcp_dart` and talks to clients over stdio.

## Why Dart

Most MCP servers are written in TypeScript or Python. Writing one in Dart keeps
the whole toolchain in the same language as the Flutter code it generates, and
it shows the protocol is language-agnostic: a client in any language can launch
and drive this server. The generators produce the exact null-safe, Equatable
based code style used across real Flutter projects.

## Tools

| Tool | What it does |
| --- | --- |
| `generate_widget` | A null-safe StatelessWidget or StatefulWidget, plus a suggested file name. |
| `generate_cubit` | A `flutter_bloc` Cubit and an Equatable state (status enum + copyWith). |
| `generate_model` | An immutable data class: const constructor, fromJson/toJson, copyWith, props. |
| `analyze_pubspec` | Parses pubspec.yaml into metadata, SDK constraints and a dependency list. |
| `summarize_project` | Walks `lib/`, counts files per layer and detects the architecture. |

`generate_model` understands `String`, `int`, `double` (handles JSON numbers),
`bool`, `DateTime` (ISO-8601) and `List<T>`, including nullable fields.

## Getting started

```bash
git clone https://github.com/santosxxdev/flutter-devtools-mcp.git
cd flutter-devtools-mcp
dart pub get
dart test
```

Run the server (it speaks over stdio, so you normally register it with a client
rather than running it by hand):

```bash
dart run bin/flutter_devtools_mcp.dart
```

For a fast-starting binary you can point a client at, compile it first:

```bash
dart compile exe bin/flutter_devtools_mcp.dart -o flutter_devtools_mcp
```

## Using it with an MCP client

### Claude Desktop

Add this to `claude_desktop_config.json` (Settings, Developer, Edit Config):

```json
{
  "mcpServers": {
    "flutter-devtools": {
      "command": "dart",
      "args": ["run", "/absolute/path/to/flutter-devtools-mcp/bin/flutter_devtools_mcp.dart"]
    }
  }
}
```

If you compiled the binary, use its path as `command` with no `args`. Restart
the client and the tools appear in its tool menu. Then ask, for example:

> Generate a Dart model called Product with id (int), name (String), price
> (double) and createdAt (DateTime).

### Other clients

Cursor and VS Code use the same `command` / `args` idea in their own MCP config.

## Project layout

```
bin/
  flutter_devtools_mcp.dart   entry point: builds the server, connects over stdio
lib/
  flutter_devtools_mcp.dart   public exports
  src/
    naming.dart               snake / camel / Pascal case conversions
    generated_file.dart       small holder for a generated file name + source
    generators/
      widget.dart             Stateless / Stateful widget generator
      cubit.dart              Cubit + Equatable state generator
      model.dart              immutable data-class generator
    analyzers/
      pubspec.dart            pubspec.yaml parser + Markdown summary
      project.dart            lib/ walker + architecture classifier
    server.dart               registers the five tools on the MCP server
test/
  generators_test.dart        unit tests
```

The generators and analyzers are plain functions that take strings and return
strings, with the MCP layer kept as a thin wrapper on top. That split is what
lets the tests cover the whole code-generation core without starting the server.

## Tech

- Dart 3
- `mcp_dart` for the MCP server
- `yaml` for pubspec parsing
- `test` for unit tests

## License

MIT. See [LICENSE](LICENSE).
