import 'package:dartz/dartz.dart';
import '../../core/errors/failures.dart';
import '../../core/utils/network_info.dart';
import '../../domain/entities/device.dart';
import '../../domain/repositories/device_repository.dart';
import '../datasources/device_local_datasource.dart';
import '../datasources/device_remote_datasource.dart';
import '../models/device_model.dart';

/// Device repository implementation
class DeviceRepositoryImpl implements DeviceRepository {
  final DeviceRemoteDataSource remoteDataSource;
  final DeviceLocalDataSource localDataSource;
  final NetworkInfo networkInfo;

  DeviceRepositoryImpl({
    required this.remoteDataSource,
    required this.localDataSource,
    required this.networkInfo,
  });

  @override
  Future<Either<Failure, List<Device>>> getDevices() async {
    if (await networkInfo.isConnected) {
      try {
        final devices = await remoteDataSource.getDevices();
        // Cache devices for offline use
        await localDataSource.cacheDevices(devices);
        return Right(devices);
      } catch (e) {
        return Left(ServerFailure(e.toString()));
      }
    } else {
      // Offline: return cached devices
      try {
        final cachedDevices = await localDataSource.getCachedDevices();
        if (cachedDevices.isEmpty) {
          return const Left(
              NetworkFailure('אין חיבור לאינטרנט ואין נתונים שמורים'));
        }
        return Right(cachedDevices);
      } catch (e) {
        return const Left(CacheFailure());
      }
    }
  }

  @override
  Future<Either<Failure, Device>> getDeviceById(String id) async {
    if (await networkInfo.isConnected) {
      try {
        final device = await remoteDataSource.getDeviceById(id);
        return Right(device);
      } catch (e) {
        return Left(ServerFailure(e.toString()));
      }
    } else {
      try {
        final cachedDevices = await localDataSource.getCachedDevices();
        final device = cachedDevices.firstWhere(
          (d) => d.id == id,
          orElse: () => throw const NotFoundFailure('מכשיר לא נמצא'),
        );
        return Right(device);
      } catch (e) {
        if (e is NotFoundFailure) {
          return Left(e);
        }
        return const Left(CacheFailure());
      }
    }
  }

  @override
  Future<Either<Failure, List<Device>>> searchDevices(String query) async {
    if (await networkInfo.isConnected) {
      try {
        final devices = await remoteDataSource.searchDevices(query);
        return Right(devices);
      } catch (e) {
        return Left(ServerFailure(e.toString()));
      }
    } else {
      try {
        final cachedDevices = await localDataSource.getCachedDevices();
        final filtered = cachedDevices.where((device) {
          final lowerQuery = query.toLowerCase();
          return device.deviceId.toLowerCase().contains(lowerQuery) ||
              device.modelType.toLowerCase().contains(lowerQuery) ||
              (device.manufacturer?.toLowerCase().contains(lowerQuery) ??
                  false);
        }).toList();
        return Right(filtered);
      } catch (e) {
        return const Left(CacheFailure());
      }
    }
  }

  @override
  Future<Either<Failure, Device>> createDevice(Device device) async {
    if (!await networkInfo.isConnected) {
      return const Left(NetworkFailure('נדרש חיבור לאינטרנט ליצירת מכשיר'));
    }

    try {
      final deviceModel = DeviceModel.fromEntity(device);
      final created = await remoteDataSource.createDevice(deviceModel);

      // Refresh cache
      await _refreshCache();

      return Right(created);
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, Device>> updateDevice(Device device) async {
    if (!await networkInfo.isConnected) {
      return const Left(NetworkFailure('נדרש חיבור לאינטרנט לעדכון מכשיר'));
    }

    try {
      final deviceModel = DeviceModel.fromEntity(device);
      final updated = await remoteDataSource.updateDevice(deviceModel);

      // Refresh cache
      await _refreshCache();

      return Right(updated);
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> deleteDevice(String id) async {
    if (!await networkInfo.isConnected) {
      return const Left(NetworkFailure('נדרש חיבור לאינטרנט למחיקת מכשיר'));
    }

    try {
      await remoteDataSource.deleteDevice(id);

      // Refresh cache
      await _refreshCache();

      return const Right(null);
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, List<Device>>> getDevicesByStatus(
      String status) async {
    if (await networkInfo.isConnected) {
      try {
        final devices = await remoteDataSource.getDevicesByStatus(status);
        return Right(devices);
      } catch (e) {
        return Left(ServerFailure(e.toString()));
      }
    } else {
      try {
        final cachedDevices = await localDataSource.getCachedDevices();
        final filtered =
            cachedDevices.where((d) => d.status.name == status).toList();
        return Right(filtered);
      } catch (e) {
        return const Left(CacheFailure());
      }
    }
  }

  @override
  Future<Either<Failure, List<Device>>> createDevicesBatch(
      List<Device> devices) async {
    if (!await networkInfo.isConnected) {
      return const Left(NetworkFailure('נדרש חיבור לאינטרנט ליצירת מכשירים'));
    }

    try {
      final deviceModels =
          devices.map((d) => DeviceModel.fromEntity(d)).toList();
      final created = await remoteDataSource.createDevicesBatch(deviceModels);

      // Refresh cache
      await _refreshCache();

      return Right(created);
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  /// Helper method to refresh cache
  Future<void> _refreshCache() async {
    try {
      final devices = await remoteDataSource.getDevices();
      await localDataSource.cacheDevices(devices);
    } catch (e) {
      // Ignore cache refresh errors
    }
  }
}
