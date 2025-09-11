sealed class AppException implements Exception {
  const AppException(this.message, [this.stackTrace]);
  final String message;
  final StackTrace? stackTrace;

  @override
  String toString() => '$runtimeType: $message';
}

class NetworkException extends AppException {
  const NetworkException(super.message, [super.st]);
}

class HttpException extends AppException {
  const HttpException({
    required String message,
    this.statusCode,
    this.data,
    this.headers,
    StackTrace? stackTrace,
  }) : super(message, stackTrace);

  final int? statusCode;
  final dynamic data;
  // Use dynamic for headers type-agnostic; mapper may set Dio Headers.
  final dynamic headers;
}

class CancelledException extends AppException {
  const CancelledException(super.message, [super.st]);
}

class CertificateException extends AppException {
  const CertificateException(super.message, [super.st]);
}

class SerializationException extends AppException {
  const SerializationException(super.message, [super.st]);
}

class UnknownException extends AppException {
  const UnknownException(super.message, [super.st]);
}

