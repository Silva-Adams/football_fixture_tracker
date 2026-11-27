import 'package:dio/dio.dart';

import '../../../../core/constants/api_constants.dart';
import '../../../../core/utils/date_utils.dart';
import '../models/fixture_model.dart';

abstract interface class FixturesRemoteDataSource {
  /// Raw API call. Both dates are inclusive, `YYYY-MM-DD` in UTC.
  /// Throws [DioException] on network/HTTP errors.
  Future<List<FixtureModel>> fetchMatches({
    required DateTime dateFrom,
    required DateTime dateTo,
  });
}

class FixturesRemoteDataSourceImpl implements FixturesRemoteDataSource {
  FixturesRemoteDataSourceImpl(this._dio);

  final Dio _dio;

  @override
  Future<List<FixtureModel>> fetchMatches({
    required DateTime dateFrom,
    required DateTime dateTo,
  }) async {
    final response = await _dio.get<Map<String, dynamic>>(
      ApiConstants.matchesEndpoint,
      queryParameters: {
        'dateFrom': AppDateUtils.toApiDate(dateFrom),
        'dateTo': AppDateUtils.toApiDate(dateTo),
      },
    );

    final matches = response.data?['matches'] as List<dynamic>? ?? const [];
    return matches
        .cast<Map<String, dynamic>>()
        .map(FixtureModel.fromJson)
        .toList();
  }
}
