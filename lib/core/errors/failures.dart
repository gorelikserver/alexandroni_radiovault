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
  const ServerFailure([String message = 'שגיאת שרת']) : super(message);
}

/// Network/Connection failures
class NetworkFailure extends Failure {
  const NetworkFailure([String message = 'אין חיבור לאינטרנט']) : super(message);
}

/// Authentication failures
class AuthFailure extends Failure {
  const AuthFailure([String message = 'שגיאת אימות']) : super(message);
}

/// Authorization failures (permission denied)
class PermissionFailure extends Failure {
  const PermissionFailure([String message = 'אין הרשאה']) : super(message);
}

/// Resource not found failures
class NotFoundFailure extends Failure {
  const NotFoundFailure([String message = 'לא נמצא']) : super(message);
}

/// Validation failures
class ValidationFailure extends Failure {
  const ValidationFailure([String message = 'שגיאת ולידציה']) : super(message);
}

/// Cache failures
class CacheFailure extends Failure {
  const CacheFailure([String message = 'שגיאת מטמון']) : super(message);
}

/// Storage failures (file operations, database)
class StorageFailure extends Failure {
  const StorageFailure([String message = 'שגיאת אחסון']) : super(message);
}

/// Timeout failures
class TimeoutFailure extends Failure {
  const TimeoutFailure([String message = 'חריגה מזמן המענה']) : super(message);
}

/// Unknown/Unexpected failures
class UnknownFailure extends Failure {
  const UnknownFailure([String message = 'שגיאה לא צפויה']) : super(message);
}

/// Business logic failures
class BusinessLogicFailure extends Failure {
  const BusinessLogicFailure(String message) : super(message);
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
