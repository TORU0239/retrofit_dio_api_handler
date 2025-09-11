import 'package:retrofit_dio_example/core/network/error_mapper.dart';

import '../models/user.dart';
import '../remote/user_api.dart';

class UserRepository {
  const UserRepository(this._api);
  final UserApi _api;

  Future<List<User>> listUsers() => guard(() => _api.getUsers());
  Future<User> getUser(int id) => guard(() => _api.getUser(id));
}
