import 'package:dio/dio.dart';

class EndpointPolicy {
  EndpointPolicy(String baseUrl) {
    final parsed = Uri.tryParse(baseUrl);
    if (parsed == null ||
        parsed.scheme != 'https' ||
        parsed.host.isEmpty ||
        parsed.userInfo.isNotEmpty ||
        parsed.hasQuery ||
        parsed.hasFragment) {
      throw ArgumentError('API endpoint must be a credential-free HTTPS URL.');
    }
    origin = parsed;
  }
  late final Uri origin;

  void check(Uri request) {
    if (request.scheme != 'https' ||
        request.host != origin.host ||
        request.port != origin.port ||
        request.userInfo.isNotEmpty) {
      throw StateError('Request endpoint rejected by origin policy.');
    }
  }

  Dio createClient(String baseUrl) => Dio(
    BaseOptions(
      baseUrl: baseUrl,
      connectTimeout: const Duration(seconds: 10),
      sendTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 15),
      followRedirects: false,
    ),
  );
}
