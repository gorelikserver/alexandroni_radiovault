import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/utils/network_info.dart';
import '../../data/datasources/device_local_datasource.dart';
import '../../data/datasources/device_remote_datasource.dart';
import '../../data/repositories/device_repository_impl.dart';
import '../../domain/entities/device.dart';
import '../../domain/repositories/device_repository.dart';

/// Network info provider
final networkInfoProvider = Provider<NetworkInfo>((ref) {
  return NetworkInfo(Connectivity());
});

/// Shared preferences provider
final sharedPreferencesProvider = FutureProvider<SharedPreferences>((ref) async {
  return await SharedPreferences.getInstance();
});

/// Device repository provider
final deviceRepositoryProvider = Provider<DeviceRepository>((ref) {
  final prefs = ref.watch(sharedPreferencesProvider).value;
  if (prefs == null) {
    throw Exception('SharedPreferences not initialized');
  }

  return DeviceRepositoryImpl(
    remoteDataSource: DeviceRemoteDataSource(),
    localDataSource: DeviceLocalDataSource(prefs),
    networkInfo: ref.watch(networkInfoProvider),
  );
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
      (failure) => state = AsyncValue.error(failure.message, StackTrace.current),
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
      (failure) => state = AsyncValue.error(failure.message, StackTrace.current),
      (devices) => state = AsyncValue.data(devices),
    );
  }

  /// Filter devices by status
  Future<void> filterByStatus(String status) async {
    state = const AsyncValue.loading();

    final result = await _repository.getDevicesByStatus(status);

    result.fold(
      (failure) => state = AsyncValue.error(failure.message, StackTrace.current),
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
}

/// Devices provider
final devicesProvider = StateNotifierProvider<DevicesNotifier, AsyncValue<List<Device>>>(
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
