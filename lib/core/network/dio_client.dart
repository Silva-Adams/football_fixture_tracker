import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../constants/api_constants.dart';

/// Builds the shared Dio instance for football-data.org.
///
/// The API key is attached by an interceptor so individual data sources
/// never touch it.
Dio createDioClient({String apiKey = ApiConstants.apiKey}) {
  final dio = Dio(
    BaseOptions(
      baseUrl: ApiConstants.baseUrl,
      connectTimeout: ApiConstants.connectTimeout,
      receiveTimeout: ApiConstants.receiveTimeout,
      responseType: ResponseType.json,
    ),
  );

  dio.interceptors.add(
    InterceptorsWrapper(
      onRequest: (options, handler) {
        if (apiKey.isNotEmpty) {
          options.headers[ApiConstants.authHeader] = apiKey;
        }
        handler.next(options);
      },
    ),
  );

  if (kDebugMode) {
    dio.interceptors.add(
      LogInterceptor(
        requestHeader: false, // keeps the API key out of logs
        responseBody: false,
        logPrint: (o) => debugPrint(o.toString()),
      ),
    );
  }

  return dio;
}
