import 'package:dartz/dartz.dart';
import '../../core/errors/failures.dart';
import '../../domain/entities/department.dart';
import '../../domain/repositories/department_repository.dart';
import '../datasources/department_remote_datasource.dart';

/// Department repository implementation
class DepartmentRepositoryImpl implements DepartmentRepository {
  final DepartmentRemoteDataSource remoteDataSource;

  DepartmentRepositoryImpl({required this.remoteDataSource});

  @override
  Future<Either<Failure, List<Department>>> getDepartments() async {
    try {
      final departments = await remoteDataSource.getDepartments();
      return Right(departments);
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, Department>> getDepartmentById(String id) async {
    try {
      final department = await remoteDataSource.getDepartmentById(id);
      return Right(department);
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, Department>> createDepartment(
      Department department) async {
    try {
      final created = await remoteDataSource.createDepartment(department);
      return Right(created);
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, Department>> updateDepartment(
      Department department) async {
    try {
      final updated = await remoteDataSource.updateDepartment(department);
      return Right(updated);
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> deleteDepartment(String id) async {
    try {
      await remoteDataSource.deleteDepartment(id);
      return const Right(null);
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> toggleDepartmentStatus(
      String id, bool isActive) async {
    try {
      await remoteDataSource.toggleDepartmentStatus(id, isActive);
      return const Right(null);
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }
}
