abstract class TokenProvider {
  Future<String?> getAccessToken();
  /// Persist the latest access token; pass null to clear.
  Future<void> updateAccessToken(String? token) async {}
}

// Simple in-memory implementation of TokenProvider for demonstration purposes.
class InMemoryTokenProvider implements TokenProvider {
  String? _token;

  InMemoryTokenProvider(this._token);

  @override
  Future<String?> getAccessToken() async => _token;

  @override
  Future<void> updateAccessToken(String? token) async {
    _token = token;
  }
}

