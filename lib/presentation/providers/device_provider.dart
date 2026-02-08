import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/enums/device_status.dart';
import '../../core/utils/network_info.dart';
import '../../data/datasources/device_local_datasource.dart';
import '../../data/datasources/device_remote_datasource.dart';
import '../../data/datasources/device_allocation_remote_datasource.dart';
import '../../data/repositories/device_repository_impl.dart';
import '../../domain/entities/device.dart';
import '../../domain/entities/device_allocation.dart';
import '../../domain/repositories/device_repository.dart';
import 'auth_provider.dart';

/// Network info provider
final networkInfoProvider = Provider<NetworkInfo>((ref) {
  return NetworkInfo(Connectivity());
});

/// Shared preferences provider (synchronous)
late final SharedPreferences _sharedPreferencesInstance;

final sharedPreferencesProvider = Provider<SharedPreferences>((ref) {
  return _sharedPreferencesInstance;
});

/// Initialize SharedPreferences (call this in main.dart before runApp)
Future<void> initializeSharedPreferences() async {
  _sharedPreferencesInstance = await SharedPreferences.getInstance();
}

/// Device repository provider
final deviceRepositoryProvider = Provider<DeviceRepository>((ref) {
  return DeviceRepositoryImpl(
    remoteDataSource: DeviceRemoteDataSource(),
    localDataSource:
        DeviceLocalDataSource(ref.watch(sharedPreferencesProvider)),
    networkInfo: ref.watch(networkInfoProvider),
  );
});

/// Device allocation datasource provider
final deviceAllocationDataSourceProvider =
    Provider<DeviceAllocationRemoteDataSource>((ref) {
  return DeviceAllocationRemoteDataSource();
});

/// Devices state notifier
class DevicesNotifier extends StateNotifier<AsyncValue<List<Device>>> {
  final DeviceRepository _repository;

  DevicesNotifier(this._repository) : super(const AsyncValue.loading()) {
    loadDevices();
  }

  /// Load all devices
  Future<void> loadDevices() async {
    state = const AsyncValue.loading();

    final result = await _repository.getDevices();

    result.fold(
      (failure) =>
          state = AsyncValue.error(failure.message, StackTrace.current),
      (devices) => state = AsyncValue.data(devices),
    );
  }

  /// Search devices
  Future<void> searchDevices(String query) async {
    if (query.isEmpty) {
      await loadDevices();
      return;
    }

    state = const AsyncValue.loading();

    final result = await _repository.searchDevices(query);

    result.fold(
      (failure) =>
          state = AsyncValue.error(failure.message, StackTrace.current),
      (devices) => state = AsyncValue.data(devices),
    );
  }

  /// Filter devices by status
  Future<void> filterByStatus(String status) async {
    state = const AsyncValue.loading();

    final result = await _repository.getDevicesByStatus(status);

    result.fold(
      (failure) =>
          state = AsyncValue.error(failure.message, StackTrace.current),
      (devices) => state = AsyncValue.data(devices),
    );
  }

  /// Refresh devices
  Future<void> refresh() async {
    await loadDevices();
  }

  /// Create device
  Future<bool> createDevice(Device device) async {
    final result = await _repository.createDevice(device);

    return result.fold(
      (failure) {
        state = AsyncValue.error(failure.message, StackTrace.current);
        return false;
      },
      (newDevice) {
        // Reload devices
        loadDevices();
        return true;
      },
    );
  }

  /// Update device
  Future<bool> updateDevice(Device device) async {
    final result = await _repository.updateDevice(device);

    return result.fold(
      (failure) {
        state = AsyncValue.error(failure.message, StackTrace.current);
        return false;
      },
      (updatedDevice) {
        // Reload devices
        loadDevices();
        return true;
      },
    );
  }

  /// Delete device
  Future<bool> deleteDevice(String id) async {
    final result = await _repository.deleteDevice(id);

    return result.fold(
      (failure) {
        state = AsyncValue.error(failure.message, StackTrace.current);
        return false;
      },
      (_) {
        // Reload devices
        loadDevices();
        return true;
      },
    );
  }

  /// Update device status with notes and photo
  Future<bool> updateDeviceStatus({
    required String deviceId,
    required String newStatus,
    required String notes,
    String? photoUrl,
  }) async {
    try {
      final remoteDataSource = DeviceRemoteDataSource();

      // Parse status string to enum
      final status = DeviceStatus.values.firstWhere(
        (s) => s.name == newStatus,
        orElse: () => DeviceStatus.available,
      );

      await remoteDataSource.updateDeviceStatus(
        deviceId: deviceId,
        newStatus: status,
        notes: notes,
        photoUrl: photoUrl,
      );

      // Reload devices
      await loadDevices();
      return true;
    } catch (e) {
      state = AsyncValue.error(
          'Failed to update device status: $e', StackTrace.current);
      return false;
    }
  }
}

/// Devices provider
final devicesProvider =
    StateNotifierProvider<DevicesNotifier, AsyncValue<List<Device>>>(
  (ref) {
    return DevicesNotifier(ref.watch(deviceRepositoryProvider));
  },
);

/// Low stock devices provider
final lowStockDevicesProvider = FutureProvider<List<Device>>((ref) async {
  final repository = ref.watch(deviceRepositoryProvider);
  final result = await repository.getLowStockDevices();

  return result.fold(
    (failure) => throw Exception(failure.message),
    (devices) => devices,
  );
});

/// Device statistics provider
final deviceStatsProvider = Provider<Map<String, int>>((ref) {
  final devicesAsync = ref.watch(devicesProvider);

  return devicesAsync.when(
    data: (devices) {
      return {
        'total': devices.length,
        'available': devices.where((d) => d.availableQuantity > 0).length,
        'allocated': devices.where((d) => d.allocatedQuantity > 0).length,
        'lowStock': devices.where((d) => d.hasLowStock).length,
      };
    },
    loading: () => {
      'total': 0,
      'available': 0,
      'allocated': 0,
      'lowStock': 0,
    },
    error: (_, __) => {
      'total': 0,
      'available': 0,
      'allocated': 0,
      'lowStock': 0,
    },
  );
});

/// Selected device provider (for detail screen)
final selectedDeviceProvider = StateProvider<Device?>((ref) => null);

/// Department devices provider - for regular users to see their department's inventory
final departmentDevicesProvider =
    FutureProvider.autoDispose.family<List<Device>, String>(
  (ref, department) async {
    final remoteDataSource = DeviceRemoteDataSource();
    try {
      return await remoteDataSource.getDevicesByDepartment(department);
    } catch (e) {
      throw Exception('Failed to fetch department devices: $e');
    }
  },
);

/// All devices provider - for admin/storekeeper to see all inventory
/// This is the same as the existing devicesProvider but kept for clarity
final allDevicesProvider = Provider<AsyncValue<List<Device>>>((ref) {
  return ref.watch(devicesProvider);
});

/// User devices provider - automatically filters based on current user's role and department
final userDevicesProvider =
    FutureProvider.autoDispose<List<Device>>((ref) async {
  final currentUser = ref.watch(currentUserProvider);

  if (currentUser == null) return [];

  // Admin and storekeeper see all devices
  if (currentUser.role.canViewAllDepartments) {
    final devicesAsync = ref.watch(devicesProvider);
    return devicesAsync.when(
      data: (devices) => devices,
      loading: () => [],
      error: (_, __) => [],
    );
  }

  // Regular users see only their department's devices
  if (currentUser.department != null) {
    final departmentDevicesAsync = ref.watch(
      departmentDevicesProvider(currentUser.department!),
    );
    return departmentDevicesAsync.when(
      data: (devices) => devices,
      loading: () => [],
      error: (_, __) => [],
    );
  }

  return [];
});

/// User allocations provider - get allocations for a specific user
final userAllocationsProvider =
    FutureProvider.autoDispose.family<List<DeviceAllocation>, String>(
  (ref, userId) async {
    final dataSource = ref.watch(deviceAllocationDataSourceProvider);
    try {
      return await dataSource.getUserAllocations(userId);
    } catch (e) {
      throw Exception('Failed to fetch user allocations: $e');
    }
  },
);

/// Department allocations provider - get allocations for a department with date range
final departmentAllocationsProvider = FutureProvider.autoDispose.family<
    List<DeviceAllocation>,
    ({String department, DateTime? startDate, DateTime? endDate})>(
  (ref, params) async {
    final dataSource = ref.watch(deviceAllocationDataSourceProvider);
    try {
      return await dataSource.getDepartmentAllocations(
        params.department,
        startDate: params.startDate,
        endDate: params.endDate,
      );
    } catch (e) {
      throw Exception('Failed to fetch department allocations: $e');
    }
  },
);

/// Department statistics provider - calculates stats for a specific department
final departmentStatsProvider =
    Provider.autoDispose.family<Map<String, int>, String>(
  (ref, department) {
    final devicesAsync = ref.watch(departmentDevicesProvider(department));

    return devicesAsync.when(
      data: (devices) {
        return {
          'total': devices.length,
          'available': devices.where((d) => d.availableQuantity > 0).length,
          'allocated': devices.where((d) => d.allocatedQuantity > 0).length,
          'lowStock': devices.where((d) => d.hasLowStock).length,
        };
      },
      loading: () => {
        'total': 0,
        'available': 0,
        'allocated': 0,
        'lowStock': 0,
      },
      error: (_, __) => {
        'total': 0,
        'available': 0,
        'allocated': 0,
        'lowStock': 0,
      },
    );
  },
);

/// User-aware device statistics provider - shows stats based on role
final userDeviceStatsProvider = Provider.autoDispose<Map<String, int>>((ref) {
  final currentUser = ref.watch(currentUserProvider);

  if (currentUser == null) {
    return {
      'total': 0,
      'available': 0,
      'allocated': 0,
      'lowStock': 0,
    };
  }

  // Admin and storekeeper see system-wide stats
  if (currentUser.role.canViewAllDepartments) {
    return ref.watch(deviceStatsProvider);
  }

  // Regular users see department stats
  if (currentUser.department != null) {
    return ref.watch(departmentStatsProvider(currentUser.department!));
  }

  return {
    'total': 0,
    'available': 0,
    'allocated': 0,
    'lowStock': 0,
  };
});
