import 'package:equatable/equatable.dart';

/// Base class for all failures in the application
abstract class Failure extends Equatable {
  final String message;

  const Failure(this.message);

  @override
  List<Object?> get props => [message];
}

/// Server/API related failures
class ServerFailure extends Failure {
  const ServerFailure([super.message = 'שגיאת שרת']);
}

/// Network/Connection failures
class NetworkFailure extends Failure {
  const NetworkFailure([super.message = 'אין חיבור לאינטרנט']);
}

/// Authentication failures
class AuthFailure extends Failure {
  const AuthFailure([super.message = 'שגיאת אימות']);
}

/// Authorization failures (permission denied)
class PermissionFailure extends Failure {
  const PermissionFailure([super.message = 'אין הרשאה']);
}

/// Resource not found failures
class NotFoundFailure extends Failure {
  const NotFoundFailure([super.message = 'לא נמצא']);
}

/// Validation failures
class ValidationFailure extends Failure {
  const ValidationFailure([super.message = 'שגיאת ולידציה']);
}

/// Cache failures
class CacheFailure extends Failure {
  const CacheFailure([super.message = 'שגיאת מטמון']);
}

/// Storage failures (file operations, database)
class StorageFailure extends Failure {
  const StorageFailure([super.message = 'שגיאת אחסון']);
}

/// Timeout failures
class TimeoutFailure extends Failure {
  const TimeoutFailure([super.message = 'חריגה מזמן המענה']);
}

/// Unknown/Unexpected failures
class UnknownFailure extends Failure {
  const UnknownFailure([super.message = 'שגיאה לא צפויה']);
}

/// Business logic failures
class BusinessLogicFailure extends Failure {
  const BusinessLogicFailure(super.message);
}

/// Helper to convert exceptions to failures
Failure exceptionToFailure(Exception exception) {
  final exceptionString = exception.toString().toLowerCase();

  if (exceptionString.contains('socket') ||
      exceptionString.contains('network') ||
      exceptionString.contains('connection')) {
    return const NetworkFailure();
  }

  if (exceptionString.contains('timeout')) {
    return const TimeoutFailure();
  }

  if (exceptionString.contains('permission') ||
      exceptionString.contains('unauthorized') ||
      exceptionString.contains('forbidden')) {
    return const PermissionFailure();
  }

  if (exceptionString.contains('not found') ||
      exceptionString.contains('404')) {
    return const NotFoundFailure();
  }

  if (exceptionString.contains('auth') ||
      exceptionString.contains('login') ||
      exceptionString.contains('token')) {
    return const AuthFailure();
  }

  if (exceptionString.contains('validation')) {
    return const ValidationFailure();
  }

  return UnknownFailure(exception.toString());
}
