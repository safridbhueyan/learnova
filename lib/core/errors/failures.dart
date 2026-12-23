/// Domain-level failure hierarchy used across repositories and application
/// services so UI layers never parse raw network, SQL, or SDK exceptions.
sealed class Failure {
  final String message;
  final String? code;
  final Object? cause;

  const Failure({
    required this.message,
    this.code,
    this.cause,
  });

  @override
  String toString() =>
      '$runtimeType(code: ${code ?? 'none'}, message: $message)';
}

final class AuthFailure extends Failure {
  const AuthFailure({
    required super.message,
    super.code,
    super.cause,
  });
}

final class UnauthorizedRoleFailure extends Failure {
  const UnauthorizedRoleFailure({
    super.message = 'You do not have permission to perform this action.',
    super.code = 'unauthorized_role',
    super.cause,
  });
}

final class NetworkFailure extends Failure {
  const NetworkFailure({
    super.message =
        'Unable to reach the server. Check your internet connection and try again.',
    super.code = 'network_error',
    super.cause,
  });
}

final class DatabaseFailure extends Failure {
  const DatabaseFailure({
    required super.message,
    super.code = 'database_error',
    super.cause,
  });
}

final class StorageFailure extends Failure {
  const StorageFailure({
    required super.message,
    super.code = 'storage_error',
    super.cause,
  });
}

final class ValidationFailure extends Failure {
  final Map<String, String> fieldErrors;

  const ValidationFailure({
    required super.message,
    this.fieldErrors = const {},
    super.code = 'validation_error',
    super.cause,
  });
}

final class OcrExtractionFailure extends Failure {
  const OcrExtractionFailure({
    required super.message,
    super.code = 'ocr_extraction_error',
    super.cause,
  });
}

final class MlPredictionFailure extends Failure {
  const MlPredictionFailure({
    required super.message,
    super.code = 'ml_prediction_error',
    super.cause,
  });
}

final class BackendNotConfiguredFailure extends Failure {
  final String serviceName;

  const BackendNotConfiguredFailure({
    required this.serviceName,
    required super.message,
    super.code = 'backend_not_configured',
  });
}

final class UnexpectedFailure extends Failure {
  const UnexpectedFailure({
    super.message = 'An unexpected error occurred. Please try again.',
    super.code = 'unexpected_error',
    super.cause,
  });
}
