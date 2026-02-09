import 'package:dartz/dartz.dart';
import '../../core/errors/failures.dart';
import '../entities/department.dart';

/// Department repository interface
abstract class DepartmentRepository {
  Future<Either<Failure, List<Department>>> getDepartments();
  Future<Either<Failure, Department>> getDepartmentById(String id);
  Future<Either<Failure, Department>> createDepartment(Department department);
  Future<Either<Failure, Department>> updateDepartment(Department department);
  Future<Either<Failure, void>> deleteDepartment(String id);
  Future<Either<Failure, void>> toggleDepartmentStatus(
    String id,
    bool isActive,
  );
}
