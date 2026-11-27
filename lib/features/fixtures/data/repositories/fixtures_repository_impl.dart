import 'package:dio/dio.dart';

import '../../../../core/errors/failures.dart';
import '../../../../core/utils/date_utils.dart';
import '../../domain/entities/fixture.dart';
import '../../domain/repositories/fixtures_repository.dart';
import '../datasources/fixtures_remote_data_source.dart';

class FixturesRepositoryImpl implements FixturesRepository {
  FixturesRepositoryImpl(this._remote);

  final FixturesRemoteDataSource _remote;

  @override
  Future<List<Fixture>> getFixturesByDate(DateTime localDate) async {
    final day = AppDateUtils.dateOnly(localDate);

    // The API filters by UTC date, but the user picks a LOCAL day. In e.g.
    // UTC+2, a 23:30 local kickoff is 21:30 UTC the same day, while a 00:30
    // local kickoff belongs to the previous UTC date. Fetching one day either
    // side (one request, within the free tier's 10-day limit) and filtering
    // locally guarantees no fixtures are missed or misplaced.
    final utcDay = DateTime.utc(day.year, day.month, day.day);

    try {
      final fixtures = await _remote.fetchMatches(
        dateFrom: utcDay.subtract(const Duration(days: 1)),
        dateTo: utcDay.add(const Duration(days: 1)),
      );

      return fixtures
          .where((f) => AppDateUtils.isSameDay(f.kickoffTime, day))
          .toList()
        ..sort((a, b) => a.kickoffTime.compareTo(b.kickoffTime));
    } on DioException catch (e) {
      throw _mapDioException(e);
    } on TypeError {
      // A cast in fromJson failed, so the JSON shape was unexpected.
      throw const ParsingFailure();
    } on FormatException {
      throw const ParsingFailure();
    }
  }

  Failure _mapDioException(DioException e) {
    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.connectionError:
        return const NetworkFailure();
      case DioExceptionType.badResponse:
        final code = e.response?.statusCode;
        return switch (code) {
          400 || 401 || 403 => const UnauthorizedFailure(),
          429 => const RateLimitFailure(),
          _ => ServerFailure(
              'Server error${code != null ? ' ($code)' : ''}.',
              statusCode: code,
            ),
        };
      default:
        // cancel, badCertificate, unknown, transformTimeout and any future
        // values added by dio.
        return ServerFailure(e.message ?? 'Unexpected error.');
    }
  }
}
