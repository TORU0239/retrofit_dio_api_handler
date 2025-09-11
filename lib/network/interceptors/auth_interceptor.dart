import 'package:dio/dio.dart';
import '../token_provider.dart';

/// Controls whether auth is applied to a request.
typedef ShouldAttachAuth = bool Function(RequestOptions options);

/// Refreshes the token when a request fails with 401 (optional).
/// Return the new token (or null if refresh failed or not applicable).
typedef TokenRefresher = Future<String?> Function();

/// Adds Authorization: Bearer <token> to outgoing requests.
/// Optionally performs a single, concurrent-safe refresh on 401 and retries the request.
class AuthInterceptor extends Interceptor {
  AuthInterceptor({
    required Dio dio,
    required TokenProvider tokenProvider,
    ShouldAttachAuth? shouldAttachAuth,
    TokenRefresher? refresher,
  }) : _dio = dio,
       _tokenProvider = tokenProvider,
       _shouldAttachAuth =
           shouldAttachAuth ?? ((options) => options.extra['skipAuth'] != true),
       _refresher = refresher;

  final Dio _dio;
  final TokenProvider _tokenProvider;
  final ShouldAttachAuth _shouldAttachAuth;
  final TokenRefresher? _refresher;

  // Ensures only one refresh runs at a time; others await the same Future.
  Future<String?>? _refreshing;

  static const _kRetriedFlag = '__retried';

  @override
  void onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    if (_shouldAttachAuth(options) &&
        !options.headers.containsKey('Authorization')) {
      final token = await _tokenProvider.getAccessToken();
      if (token != null && token.isNotEmpty) {
        options.headers['Authorization'] = 'Bearer $token';
      }
    }
    handler.next(options);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) async {
    final res = err.response;
    final opts = err.requestOptions;

    final isUnauthorized = res?.statusCode == 401;
    final alreadyRetried = (opts.extra[_kRetriedFlag] == true);
    final shouldAttach = _shouldAttachAuth(opts);

    // Only attempt refresh if:
    // - We have a refresher
    // - Response is 401
    // - This request uses auth and hasn't been retried
    if (_refresher != null &&
        isUnauthorized &&
        shouldAttach &&
        !alreadyRetried) {
      try {
        // Start or await single refresh
        _refreshing ??= _refresher!();
        final newToken = await _refreshing;
        _refreshing = null;

        if (newToken != null && newToken.isNotEmpty) {
          // Persist and retry the original request with new token
          await _tokenProvider.updateAccessToken(newToken);

          final newHeaders = Map<String, dynamic>.from(opts.headers);
          newHeaders['Authorization'] = 'Bearer $newToken';

          final retryOptions = Options(
            method: opts.method,
            headers: newHeaders,
            responseType: opts.responseType,
            contentType: opts.contentType,
            followRedirects: opts.followRedirects,
            receiveDataWhenStatusError: opts.receiveDataWhenStatusError,
            sendTimeout: opts.sendTimeout,
            receiveTimeout: opts.receiveTimeout,
          );

          final retryExtra = Map<String, dynamic>.from(opts.extra);
          retryExtra[_kRetriedFlag] = true;

          final response = await _dio.request(
            opts.path,
            data: opts.data,
            queryParameters: opts.queryParameters,
            options: retryOptions.copyWith(extra: retryExtra),
            cancelToken: opts.cancelToken,
          );

          handler.resolve(response);
          return;
        }
      } catch (_) {
        // Fall through to original error if refresh fails
        _refreshing = null;
      }
    }

    handler.next(err);
  }
}
