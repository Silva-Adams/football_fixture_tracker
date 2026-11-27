import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:football_fixture_tracker/core/errors/failures.dart';
import 'package:football_fixture_tracker/features/fixtures/data/datasources/fixtures_remote_data_source.dart';
import 'package:football_fixture_tracker/features/fixtures/data/models/fixture_model.dart';
import 'package:football_fixture_tracker/features/fixtures/data/repositories/fixtures_repository_impl.dart';
import 'package:football_fixture_tracker/features/fixtures/domain/entities/fixture.dart';

/// Shape taken from the football-data.org v4 /matches response.
Map<String, dynamic> matchJson({
  int id = 1,
  String utcDate = '2026-11-28T15:00:00Z',
  String status = 'FINISHED',
  int? home = 2,
  int? away = 1,
}) =>
    {
      'area': {'id': 2072, 'name': 'England'},
      'competition': {
        'id': 2021,
        'name': 'Premier League',
        'code': 'PL',
        'emblem': 'https://crests.football-data.org/PL.png',
      },
      'id': id,
      'utcDate': utcDate,
      'status': status,
      'matchday': 13,
      'homeTeam': {
        'id': 57,
        'name': 'Arsenal FC',
        'shortName': 'Arsenal',
        'tla': 'ARS',
        'crest': 'https://crests.football-data.org/57.png',
      },
      'awayTeam': {
        'id': 61,
        'name': 'Chelsea FC',
        'shortName': 'Chelsea',
        'tla': 'CHE',
        'crest': 'https://crests.football-data.org/61.png',
      },
      'score': {
        'winner': 'HOME_TEAM',
        'fullTime': {'home': home, 'away': away},
        'halfTime': {'home': 1, 'away': 0},
      },
    };

class FakeRemote implements FixturesRemoteDataSource {
  FakeRemote({this.matches = const [], this.error});

  final List<FixtureModel> matches;
  final DioException? error;
  DateTime? requestedFrom;
  DateTime? requestedTo;

  @override
  Future<List<FixtureModel>> fetchMatches({
    required DateTime dateFrom,
    required DateTime dateTo,
  }) async {
    requestedFrom = dateFrom;
    requestedTo = dateTo;
    if (error != null) throw error!;
    return matches;
  }
}

DioException httpError(int code) {
  final req = RequestOptions(path: '/matches');
  return DioException(
    requestOptions: req,
    type: DioExceptionType.badResponse,
    response: Response(requestOptions: req, statusCode: code),
  );
}

void main() {
  group('FixtureModel.fromJson', () {
    test('parses teams, league, score and status', () {
      final f = FixtureModel.fromJson(matchJson());

      expect(f.id, 1);
      expect(f.homeTeam.shortName, 'Arsenal');
      expect(f.awayTeam.tla, 'CHE');
      expect(f.league.code, 'PL');
      expect(f.league.areaName, 'England');
      expect(f.homeScore, 2);
      expect(f.awayScore, 1);
      expect(f.status, MatchStatus.finished);
      expect(f.matchday, 13);
    });

    test('converts UTC kickoff to local time', () {
      final f = FixtureModel.fromJson(matchJson());
      expect(f.kickoffTime.isUtc, isFalse);
      expect(
        f.kickoffTime.toUtc(),
        DateTime.utc(2026, 11, 28, 15),
      );
    });

    test('scheduled match has null scores', () {
      final f = FixtureModel.fromJson(
        matchJson(status: 'TIMED', home: null, away: null),
      );
      expect(f.status, MatchStatus.scheduled);
      expect(f.homeScore, isNull);
      expect(f.awayScore, isNull);
    });

    test('maps API statuses', () {
      expect(FixtureModel.parseStatus('IN_PLAY'), MatchStatus.live);
      expect(FixtureModel.parseStatus('PAUSED'), MatchStatus.halfTime);
      expect(FixtureModel.parseStatus('POSTPONED'), MatchStatus.postponed);
      expect(FixtureModel.parseStatus('SOMETHING_NEW'), MatchStatus.unknown);
      expect(FixtureModel.parseStatus(null), MatchStatus.unknown);
    });

    test('handles undecided (null) teams', () {
      final json = matchJson()
        ..['homeTeam'] = {
          'id': null,
          'name': null,
          'shortName': null,
          'tla': null,
          'crest': null,
        };
      final f = FixtureModel.fromJson(json);
      expect(f.homeTeam.name, 'TBD');
    });
  });

  group('FixturesRepositoryImpl', () {
    test('requests a ±1 day UTC window and keeps only the local day, sorted',
        () async {
      final selected = DateTime(2026, 11, 28);
      // Build kickoffs from LOCAL times so the test passes in any timezone.
      String utc(DateTime local) => local.toUtc().toIso8601String();

      final remote = FakeRemote(matches: [
        FixtureModel.fromJson(
            matchJson(id: 1, utcDate: utc(DateTime(2026, 11, 28, 20)))),
        FixtureModel.fromJson(
            matchJson(id: 2, utcDate: utc(DateTime(2026, 11, 28, 12, 30)))),
        FixtureModel.fromJson(
            matchJson(id: 3, utcDate: utc(DateTime(2026, 11, 27, 23, 59)))),
        FixtureModel.fromJson(
            matchJson(id: 4, utcDate: utc(DateTime(2026, 11, 29, 0, 1)))),
      ]);

      final result =
          await FixturesRepositoryImpl(remote).getFixturesByDate(selected);

      expect(result.map((f) => f.id), [2, 1]);
      expect(remote.requestedFrom, DateTime.utc(2026, 11, 27));
      expect(remote.requestedTo, DateTime.utc(2026, 11, 29));
    });

    test('maps HTTP errors to Failures', () async {
      Future<void> expectFailure(int code, Matcher matcher) => expectLater(
            FixturesRepositoryImpl(FakeRemote(error: httpError(code)))
                .getFixturesByDate(DateTime(2026, 11, 28)),
            throwsA(matcher),
          );

      await expectFailure(403, isA<UnauthorizedFailure>());
      await expectFailure(429, isA<RateLimitFailure>());
      await expectFailure(500, isA<ServerFailure>());
    });

    test('maps connection errors to NetworkFailure', () async {
      final remote = FakeRemote(
        error: DioException(
          requestOptions: RequestOptions(path: '/matches'),
          type: DioExceptionType.connectionError,
        ),
      );
      expect(
        FixturesRepositoryImpl(remote).getFixturesByDate(DateTime(2026, 11, 28)),
        throwsA(isA<NetworkFailure>()),
      );
    });
  });
}
