import 'package:flutter_devtools_mcp/flutter_devtools_mcp.dart';
import 'package:test/test.dart';

void main() {
  test('naming conversions handle mixed input styles', () {
    expect(toPascalCase('profile card'), 'ProfileCard');
    expect(toPascalCase('profile_card'), 'ProfileCard');
    expect(toPascalCase('profileCard'), 'ProfileCard');
    expect(toCamelCase('Profile Card'), 'profileCard');
    expect(toSnakeCase('ProfileCard'), 'profile_card');
  });

  test('generateWidget produces a StatelessWidget by default', () {
    final f = generateWidget('profile card');
    expect(f.fileName, 'profile_card.dart');
    expect(f.code, contains('class ProfileCard extends StatelessWidget'));
    expect(f.code, contains('const ProfileCard({super.key})'));
  });

  test('generateWidget produces a StatefulWidget when requested', () {
    final f = generateWidget('counter', stateful: true);
    expect(f.code, contains('class Counter extends StatefulWidget'));
    expect(f.code, contains('State<Counter> createState() => _CounterState();'));
  });

  test('generateCubit returns cubit and state files linked via part', () {
    final files = generateCubit('auth');
    final names = files.map((f) => f.fileName).toList()..sort();
    expect(names, ['auth_cubit.dart', 'auth_state.dart']);

    final cubit = files.firstWhere((f) => f.fileName == 'auth_cubit.dart');
    final state = files.firstWhere((f) => f.fileName == 'auth_state.dart');
    expect(cubit.code, contains('class AuthCubit extends Cubit<AuthState>'));
    expect(cubit.code, contains("part 'auth_state.dart';"));
    expect(state.code, contains("part of 'auth_cubit.dart';"));
    expect(state.code,
        contains('enum AuthStatus { initial, loading, success, failure }'));
  });

  test('generateModel builds fromJson/toJson/copyWith with correct types', () {
    final f = generateModel('user', const [
      ModelField(name: 'id', type: 'int'),
      ModelField(name: 'name', type: 'String'),
      ModelField(name: 'price', type: 'double'),
      ModelField(name: 'createdAt', type: 'DateTime'),
      ModelField(name: 'nickname', type: 'String', nullable: true),
      ModelField(name: 'tags', type: 'List<String>'),
    ]);

    expect(f.fileName, 'user.dart');
    expect(f.code, contains('class User extends Equatable'));
    expect(f.code, contains("price: (json['price'] as num).toDouble()"));
    expect(f.code,
        contains("createdAt: DateTime.parse(json['createdAt'] as String)"));
    expect(f.code, contains("'createdAt': createdAt.toIso8601String()"));
    expect(f.code, contains('final String? nickname;'));
    expect(
      f.code,
      contains(
          "tags: (json['tags'] as List<dynamic>).map((e) => e as String).toList()"),
    );
    expect(f.code,
        contains('props => [id, name, price, createdAt, nickname, tags];'));
  });

  test('analyzePubspec extracts metadata and dependencies', () {
    const yaml = '''
name: my_app
description: A sample app.
version: 1.2.3+4
environment:
  sdk: ">=3.5.0 <4.0.0"
  flutter: ">=3.24.0"
dependencies:
  flutter:
    sdk: flutter
  dio: ^5.7.0
dev_dependencies:
  flutter_lints: ^5.0.0
flutter:
  uses-material-design: true
  assets:
    - assets/logo.png
''';
    final s = analyzePubspec(yaml);
    expect(s.name, 'my_app');
    expect(s.version, '1.2.3+4');
    expect(s.sdkConstraint, '>=3.5.0 <4.0.0');
    expect(s.usesMaterialDesign, isTrue);
    expect(s.assetCount, 1);
    expect(s.dependencies.firstWhere((d) => d.name == 'dio').constraint, '^5.7.0');
    expect(s.dependencies.firstWhere((d) => d.name == 'flutter').constraint,
        'sdk: flutter');

    final md = formatPubspecSummary(s);
    expect(md, contains('# my_app'));
    expect(md, contains('`dio`: ^5.7.0'));
  });

  test('classifyLibFiles counts layers and detects patterns', () {
    final s = classifyLibFiles([
      'main.dart',
      'presentation/pages/home_page.dart',
      'presentation/widgets/button.dart',
      'data/repositories/user_repo.dart',
      'domain/entities/user.dart',
      'core/theme/app_theme.dart',
    ]);

    expect(s.totalDartFiles, 6);
    expect(s.byLayer['presentation'], 2);
    expect(s.byLayer['data'], 1);
    expect(s.byLayer['(root)'], 1);
    expect(s.detected.any((d) => d.contains('Presentation')), isTrue);
    expect(s.detected.any((d) => d.contains('Domain')), isTrue);
  });
}
