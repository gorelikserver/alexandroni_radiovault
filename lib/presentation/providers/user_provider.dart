import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/enums/user_role.dart';
import '../../data/datasources/user_remote_datasource.dart';
import '../../data/repositories/user_repository_impl.dart';
import '../../domain/entities/app_user.dart';
import '../../domain/repositories/user_repository.dart';

/// User repository provider
final userRepositoryProvider = Provider<UserRepository>((ref) {
  return UserRepositoryImpl(
    remoteDataSource: UserRemoteDataSource(),
  );
});

/// Users list provider
final usersProvider = FutureProvider.autoDispose<List<AppUser>>((ref) async {
  final repository = ref.watch(userRepositoryProvider);
  final result = await repository.getUsers();

  return result.fold(
    (failure) => throw Exception(failure.message),
    (users) => users,
  );
});

/// User by ID provider
final userByIdProvider =
    FutureProvider.autoDispose.family<AppUser, String>((ref, id) async {
  final repository = ref.watch(userRepositoryProvider);
  final result = await repository.getUserById(id);

  return result.fold(
    (failure) => throw Exception(failure.message),
    (user) => user,
  );
});

/// Filtered users by role provider
final filteredUsersByRoleProvider =
    Provider.autoDispose.family<AsyncValue<List<AppUser>>, UserRole?>(
        (ref, role) {
  final usersAsync = ref.watch(usersProvider);

  return usersAsync.when(
    data: (users) {
      if (role == null) {
        return AsyncValue.data(users);
      }
      final filtered = users.where((u) => u.role == role).toList();
      return AsyncValue.data(filtered);
    },
    loading: () => const AsyncValue.loading(),
    error: (error, stack) => AsyncValue.error(error, stack),
  );
});

/// User controller for mutations
class UserController extends StateNotifier<AsyncValue<void>> {
  final UserRepository _repository;

  UserController(this._repository) : super(const AsyncValue.data(null));

  Future<void> createUser(AppUser user, String password) async {
    state = const AsyncValue.loading();
    final result = await _repository.createUser(user, password);
    state = result.fold(
      (failure) => AsyncValue.error(failure.message, StackTrace.current),
      (_) => const AsyncValue.data(null),
    );
  }

  Future<void> updateUser(AppUser user) async {
    state = const AsyncValue.loading();
    final result = await _repository.updateUser(user);
    state = result.fold(
      (failure) => AsyncValue.error(failure.message, StackTrace.current),
      (_) => const AsyncValue.data(null),
    );
  }

  Future<void> deleteUser(String id) async {
    state = const AsyncValue.loading();
    final result = await _repository.deleteUser(id);
    state = result.fold(
      (failure) => AsyncValue.error(failure.message, StackTrace.current),
      (_) => const AsyncValue.data(null),
    );
  }

  Future<void> toggleUserStatus(String id, bool isActive) async {
    state = const AsyncValue.loading();
    final result = await _repository.toggleUserStatus(id, isActive);
    state = result.fold(
      (failure) => AsyncValue.error(failure.message, StackTrace.current),
      (_) => const AsyncValue.data(null),
    );
  }
}

/// User controller provider
final userControllerProvider =
    StateNotifierProvider<UserController, AsyncValue<void>>((ref) {
  return UserController(ref.watch(userRepositoryProvider));
});
