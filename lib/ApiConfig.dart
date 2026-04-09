class ApiConfig {
  final String scheme;
  final String host;
  final int port;
  final String apiKey;

  ApiConfig({
    required this.scheme,
    required this.host,
    required this.port,
    required this.apiKey,
  });

  String get baseURL => "$scheme://$host:$port";
}