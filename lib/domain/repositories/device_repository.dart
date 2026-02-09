import 'package:dartz/dartz.dart';
import '../../core/errors/failures.dart';
import '../entities/device.dart';

/// Device repository interface
abstract class DeviceRepository {
  /// Get all devices
  Future<Either<Failure, List<Device>>> getDevices();

  /// Get device by ID
  Future<Either<Failure, Device>> getDeviceById(String id);

  /// Search devices by query
  Future<Either<Failure, List<Device>>> searchDevices(String query);

  /// Create new device
  Future<Either<Failure, Device>> createDevice(Device device);

  /// Update device
  Future<Either<Failure, Device>> updateDevice(Device device);

  /// Delete device
  Future<Either<Failure, void>> deleteDevice(String id);

  /// Get devices by status
  Future<Either<Failure, List<Device>>> getDevicesByStatus(String status);

  /// Create multiple devices in batch
  Future<Either<Failure, List<Device>>> createDevicesBatch(List<Device> devices);
}
