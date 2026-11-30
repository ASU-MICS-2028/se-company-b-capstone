import 'dart:convert';
import 'dart:io';

const String defaultApiBaseUrl = String.fromEnvironment(
  'API_BASE_URL',
  defaultValue: 'http://localhost:8000',
);

class HealthInfo {
  const HealthInfo({
    required this.status,
    required this.version,
    required this.db,
  });

  final String status;
  final String version;
  final String db;

  factory HealthInfo.fromJson(Map<String, dynamic> json) {
    return HealthInfo(
      status: json['status'] as String,
      version: json['version'] as String,
      db: json['db'] as String,
    );
  }
}

typedef HealthLoader = Future<HealthInfo> Function();

Future<HealthInfo> fetchApiHealth({
  String baseUrl = defaultApiBaseUrl,
  Duration timeout = const Duration(seconds: 5),
}) async {
  final uri = Uri.parse(baseUrl).resolve('/api/health');
  final client = HttpClient()..connectionTimeout = timeout;
  try {
    final request = await client.getUrl(uri).timeout(timeout);
    request.headers.set(HttpHeaders.acceptHeader, 'application/json');
    final response = await request.close().timeout(timeout);
    if (response.statusCode != HttpStatus.ok) {
      throw HttpException('Health check failed (${response.statusCode})', uri: uri);
    }
    final body = await response.transform(utf8.decoder).join().timeout(timeout);
    final decoded = jsonDecode(body) as Map<String, dynamic>;
    return HealthInfo.fromJson(decoded);
  } finally {
    client.close(force: true);
  }
}
