// api_client.dart
import 'package:dio/dio.dart';
import 'package:retrofit/retrofit.dart';

part 'api_client.g.dart';

@RestApi()
abstract class ApiClient {
  factory ApiClient(Dio dio, {String? baseUrl}) = _ApiClient;

  // example endpoint
  @GET('/health')
  Future<void> health();

  @GET('/users/{id}')
  Future<String> getUser(@Path('id') String id);
}
