import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'config.dart';

class ServerHealth {
  const ServerHealth({required this.database, required this.serverTime});

  final bool database;
  final DateTime serverTime;
}

class ApiClient {
  ApiClient(String baseUrl)
    : _dio = Dio(
        BaseOptions(
          baseUrl: '$baseUrl/api/v1/',
          connectTimeout: const Duration(seconds: 5),
          receiveTimeout: const Duration(seconds: 10),
          headers: {'Accept': 'application/json'},
        ),
      );

  final Dio _dio;

  Future<ServerHealth> health() async {
    final response = await _dio.get<Map<String, dynamic>>('health');
    final data = response.data!;
    return ServerHealth(
      database: data['database'] as bool,
      serverTime: DateTime.parse(data['server_time'] as String),
    );
  }
}

final apiClientProvider = Provider((ref) => ApiClient(apiBaseUrl));

final serverHealthProvider = FutureProvider(
  (ref) => ref.watch(apiClientProvider).health(),
);
