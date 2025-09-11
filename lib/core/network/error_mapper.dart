import 'dart:io';
import 'package:dio/dio.dart';
import 'package:retrofit_dio_example/core/errors/app_exception.dart';

/// Convert any error to a domain-friendly AppException.
AppException mapError(Object error, [StackTrace? st]) {
  if (error is AppException) return error;

  if (error is DioException) {
    final status = error.response?.statusCode;
    final data = error.response?.data;

    switch (error.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.sendTimeout:
        return NetworkException('Network timeout', st ?? error.stackTrace);

      case DioExceptionType.connectionError:
        return NetworkException('Connection error', st ?? error.stackTrace);

      case DioExceptionType.badCertificate:
        return CertificateException('Bad TLS certificate', st ?? error.stackTrace);

      case DioExceptionType.cancel:
        return CancelledException('Request cancelled', st ?? error.stackTrace);

      case DioExceptionType.badResponse:
        return HttpException(
          message: _serverMessage(data) ?? 'Server error (${status ?? 'unknown'})',
          statusCode: status,
          data: data,
          headers: error.response?.headers,
          stackTrace: st ?? error.stackTrace,
        );

      case DioExceptionType.unknown:
        final underlying = error.error;
        if (underlying is SocketException) {
          return NetworkException('No internet connection', st ?? error.stackTrace);
        }
        return UnknownException('Unknown network error', st ?? error.stackTrace);
    }
  }

  if (error is SocketException) {
    return NetworkException('No internet connection', st);
  }
  if (error is FormatException || error is TypeError) {
    return SerializationException('Failed to parse data', st);
  }

  return UnknownException('Unexpected error', st);
}

/// Extracts a human-friendly error message from common API shapes.
String? _serverMessage(dynamic data) {
  if (data == null) return null;

  try {
    if (data is Map<String, dynamic>) {
      for (final k in ['message', 'error', 'detail', 'title']) {
        final v = data[k];
        if (v is String && v.trim().isNotEmpty) return v;
      }
      final errors = data['errors'];
      if (errors is List && errors.isNotEmpty) {
        final first = errors.first;
        if (first is Map && first['message'] is String) return first['message'] as String;
        if (first is String) return first;
      }
    }
    if (data is String && data.trim().isNotEmpty) return data;
  } catch (_) {
    // best-effort
  }
  return null;
}

/// Helper to wrap calls and map errors to AppException.
Future<T> guard<T>(Future<T> Function() task) async {
  try {
    return await task();
  } catch (e, st) {
    throw mapError(e, st);
  }
}

