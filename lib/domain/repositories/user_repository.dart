import 'package:dartz/dartz.dart';
import '../../core/errors/failures.dart';
import '../entities/app_user.dart';

/// User repository interface
abstract class UserRepository {
  Future<Either<Failure, List<AppUser>>> getUsers();
  Future<Either<Failure, AppUser>> getUserById(String id);
  Future<Either<Failure, AppUser>> createUser(AppUser user, String password);
  Future<Either<Failure, AppUser>> updateUser(AppUser user);
  Future<Either<Failure, void>> deleteUser(String id);
  Future<Either<Failure, void>> toggleUserStatus(String id, bool isActive);
}
