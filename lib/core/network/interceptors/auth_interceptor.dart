import 'package:dio/dio.dart';
import '../token_provider.dart';

typedef ShouldAttachAuth = bool Function(RequestOptions options);
typedef TokenRefresher = Future<String?> Function();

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

    if (_refresher != null &&
        isUnauthorized &&
        shouldAttach &&
        !alreadyRetried) {
      try {
        _refreshing ??= _refresher();
        final newToken = await _refreshing;
        _refreshing = null;

        if (newToken != null && newToken.isNotEmpty) {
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

          final url = opts.uri.toString();
          final response = await _dio.request(
            url,
            data: opts.data,
            options: retryOptions.copyWith(extra: retryExtra),
            cancelToken: opts.cancelToken,
          );

          handler.resolve(response);
          return;
        }
      } catch (_) {
        _refreshing = null;
      }
    }

    handler.next(err);
  }
}
