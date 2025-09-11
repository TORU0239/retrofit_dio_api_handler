import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:retrofit_dio_example/core/errors/app_exception.dart';
import 'package:retrofit_dio_example/core/network/error_mapper.dart';

void main() {
  group('mapError', () {
    test('maps Dio connection timeout to NetworkException', () {
      final req = RequestOptions(path: '/timeout');
      final err = DioException(
        requestOptions: req,
        type: DioExceptionType.connectionTimeout,
      );

      final mapped = mapError(err);
      expect(mapped, isA<NetworkException>());
      expect(mapped.toString(), contains('Network timeout'));
    });

    test('maps badResponse to HttpException and extracts message', () {
      final req = RequestOptions(path: '/users');
      final resp = Response(
        requestOptions: req,
        statusCode: 400,
        data: {'message': 'Boom'},
      );
      final err = DioException(
        requestOptions: req,
        response: resp,
        type: DioExceptionType.badResponse,
      );

      final mapped = mapError(err);
      expect(mapped, isA<HttpException>());
      expect((mapped as HttpException).statusCode, 400);
      expect(mapped.message, contains('Boom'));
    });

    test('maps SocketException to NetworkException', () {
      final se = const SocketException('No internet');
      final mapped = mapError(se);
      expect(mapped, isA<NetworkException>());
    });
  });

  group('guard', () {
    test('wraps thrown DioException into AppException', () async {
      final req = RequestOptions(path: '/boom');
      final err = DioException(
        requestOptions: req,
        type: DioExceptionType.connectionError,
        error: const SocketException('No internet'),
      );

      Future<void> failing() async => throw err;

      expect(
        guard(() => failing()),
        throwsA(isA<AppException>()),
      );
    });
  });
}

