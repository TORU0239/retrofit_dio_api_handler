import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:retrofit_dio_example/core/network/config.dart';
import 'package:retrofit_dio_example/core/network/dio_provider.dart';

import '../../users/data/remote/user_api.dart';
import '../../users/data/repositories/user_repository.dart';
import '../../users/data/models/user.dart';

class UserPage extends StatefulWidget {
  const UserPage({super.key});

  @override
  State<UserPage> createState() => _UserPageState();
}

class _UserPageState extends State<UserPage> {
  late final Future<List<User>> _future;

  @override
  void initState() {
    super.initState();
    final config = const ApiConfig(
      baseUrl: "https://jsonplaceholder.typicode.com",
    );
    final dio = DioProvider.create(config, enableLogging: true);
    final api = UserApi(dio, baseUrl: config.baseUrl);
    final repo = UserRepository(api);
    _future = repo.listUsers();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Users', style: TextStyle(color: Colors.white)),
        backgroundColor: Colors.amber,
        systemOverlayStyle: SystemUiOverlayStyle.light,
      ),
      body: FutureBuilder<List<User>>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  'Error: ${snapshot.error}',
                  style: const TextStyle(color: Colors.red),
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }

          final users = snapshot.data ?? [];
          if (users.isEmpty) {
            return const Center(child: Text('No users found.'));
          }

          return ListView.separated(
            itemCount: users.length,
            separatorBuilder: (_, _) => const Divider(height: 1),
            itemBuilder: (context, index) {
              final user = users[index];
              return ListTile(
                title: Text(user.name),
                subtitle: Text('${user.email} • ${user.address.city}'),
                trailing: Text('#${user.id}'),
                onTap: () {
                  // Handle user tap, e.g., navigate to user details page
                  var snackbar = SnackBar(
                    content: Text('Tapped on ${user.name}'),
                  );
                  ScaffoldMessenger.of(context).showSnackBar(snackbar);
                },
              );
            },
          );
        },
      ),
    );
  }
}
