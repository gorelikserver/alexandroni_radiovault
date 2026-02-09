import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/datasources/department_remote_datasource.dart';
import '../../data/repositories/department_repository_impl.dart';
import '../../domain/entities/department.dart';
import '../../domain/repositories/department_repository.dart';

/// Department repository provider
final departmentRepositoryProvider = Provider<DepartmentRepository>((ref) {
  return DepartmentRepositoryImpl(
    remoteDataSource: DepartmentRemoteDataSource(),
  );
});

/// Departments list provider
final departmentsProvider =
    FutureProvider.autoDispose<List<Department>>((ref) async {
  final repository = ref.watch(departmentRepositoryProvider);
  final result = await repository.getDepartments();

  return result.fold(
    (failure) => throw Exception(failure.message),
    (departments) => departments,
  );
});

/// Department by ID provider
final departmentByIdProvider =
    FutureProvider.autoDispose.family<Department, String>((ref, id) async {
  final repository = ref.watch(departmentRepositoryProvider);
  final result = await repository.getDepartmentById(id);

  return result.fold(
    (failure) => throw Exception(failure.message),
    (department) => department,
  );
});

/// Department controller for mutations
class DepartmentController extends StateNotifier<AsyncValue<void>> {
  final DepartmentRepository _repository;

  DepartmentController(this._repository) : super(const AsyncValue.data(null));

  Future<void> createDepartment(Department department) async {
    state = const AsyncValue.loading();
    final result = await _repository.createDepartment(department);
    state = result.fold(
      (failure) => AsyncValue.error(failure.message, StackTrace.current),
      (_) => const AsyncValue.data(null),
    );
  }

  Future<void> updateDepartment(Department department) async {
    state = const AsyncValue.loading();
    final result = await _repository.updateDepartment(department);
    state = result.fold(
      (failure) => AsyncValue.error(failure.message, StackTrace.current),
      (_) => const AsyncValue.data(null),
    );
  }

  Future<void> deleteDepartment(String id) async {
    state = const AsyncValue.loading();
    final result = await _repository.deleteDepartment(id);
    state = result.fold(
      (failure) => AsyncValue.error(failure.message, StackTrace.current),
      (_) => const AsyncValue.data(null),
    );
  }

  Future<void> toggleDepartmentStatus(String id, bool isActive) async {
    state = const AsyncValue.loading();
    final result = await _repository.toggleDepartmentStatus(id, isActive);
    state = result.fold(
      (failure) => AsyncValue.error(failure.message, StackTrace.current),
      (_) => const AsyncValue.data(null),
    );
  }
}

/// Department controller provider
final departmentControllerProvider =
    StateNotifierProvider<DepartmentController, AsyncValue<void>>((ref) {
  return DepartmentController(ref.watch(departmentRepositoryProvider));
});
