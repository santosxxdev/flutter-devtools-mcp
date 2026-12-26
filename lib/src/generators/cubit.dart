import '../generated_file.dart';
import '../naming.dart';

/// Generates a `flutter_bloc` Cubit together with an Equatable state class with
/// a status enum and copyWith, matching the structure used in production apps.
///
/// Returns two files: `<name>_cubit.dart` and `<name>_state.dart`.
List<GeneratedFile> generateCubit(String name) {
  final base = toPascalCase(name);
  final snake = toSnakeCase(name);

  final stateFile = GeneratedFile(
    '${snake}_state.dart',
    '''
part of '${snake}_cubit.dart';

enum ${base}Status { initial, loading, success, failure }

class ${base}State extends Equatable {
  const ${base}State({
    this.status = ${base}Status.initial,
    this.error,
  });

  final ${base}Status status;
  final String? error;

  ${base}State copyWith({
    ${base}Status? status,
    String? error,
  }) {
    return ${base}State(
      status: status ?? this.status,
      error: error ?? this.error,
    );
  }

  @override
  List<Object?> get props => [status, error];
}
''',
  );

  final cubitFile = GeneratedFile(
    '${snake}_cubit.dart',
    '''
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

part '${snake}_state.dart';

class ${base}Cubit extends Cubit<${base}State> {
  ${base}Cubit() : super(const ${base}State());

  Future<void> load() async {
    emit(state.copyWith(status: ${base}Status.loading));
    try {
      // TODO: perform work here.
      emit(state.copyWith(status: ${base}Status.success));
    } catch (e) {
      emit(state.copyWith(
        status: ${base}Status.failure,
        error: e.toString(),
      ));
    }
  }
}
''',
  );

  return [cubitFile, stateFile];
}
