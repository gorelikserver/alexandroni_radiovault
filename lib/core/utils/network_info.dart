import 'package:connectivity_plus/connectivity_plus.dart';

/// Network information utility
class NetworkInfo {
  final Connectivity _connectivity;

  NetworkInfo(this._connectivity);

  /// Check if device is connected to internet
  Future<bool> get isConnected async {
    try {
      final result = await _connectivity.checkConnectivity();
      return result != ConnectivityResult.none;
    } catch (e) {
      return false;
    }
  }

  /// Get connectivity stream
  Stream<ConnectivityResult> get onConnectivityChanged {
    return _connectivity.onConnectivityChanged;
  }

  /// Check specific connectivity type
  Future<bool> isConnectedTo(ConnectivityResult type) async {
    final result = await _connectivity.checkConnectivity();
    return result == type;
  }

  /// Check if connected via WiFi
  Future<bool> get isConnectedViaWiFi async {
    return isConnectedTo(ConnectivityResult.wifi);
  }

  /// Check if connected via mobile data
  Future<bool> get isConnectedViaMobile async {
    return isConnectedTo(ConnectivityResult.mobile);
  }
}
