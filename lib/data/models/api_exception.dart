/// Exception terstruktur untuk error yang dikembalikan oleh API Server atau Mock API.
class ApiException implements Exception {
  const ApiException({
    required this.code,
    required this.message,
    this.statusCode = 400,
  });

  final String code;
  final String message;
  final int statusCode;

  @override
  String toString() => 'ApiException($statusCode, $code): $message';
}
