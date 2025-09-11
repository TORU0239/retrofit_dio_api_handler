import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:pretty_dio_logger/pretty_dio_logger.dart';

import 'config.dart';

class DioProvider {
  static Dio create(
    ApiConfig config, {
    List<Interceptor> interceptors = const [],
    bool enableLogging = kDebugMode,
  }) {
    final options = BaseOptions(
      baseUrl: config.baseUrl,
      connectTimeout: config.connectTimeout,
      receiveTimeout: config.receiveTimeout,
      headers: config.defaultHeaders,
    );

    final dio = Dio(options);

    // Custom interceptors (e.g., authentication tokens) can be passed in from the app.
    if (interceptors.isNotEmpty) {
      dio.interceptors.addAll(interceptors);
    }

    // Pretty logging in debug builds
    if (enableLogging) {
      dio.interceptors.add(
        PrettyDioLogger(
          requestHeader: true,
          requestBody: true,
          responseBody: true,
          responseHeader: false,
          error: true,
          compact: true,
          maxWidth: 90,
        ),
      );
    }

    return dio;
  }
}

