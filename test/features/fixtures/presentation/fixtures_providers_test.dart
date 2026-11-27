import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:football_fixture_tracker/core/errors/failures.dart';
import 'package:football_fixture_tracker/features/fixtures/domain/entities/fixture.dart';
import 'package:football_fixture_tracker/features/fixtures/domain/repositories/fixtures_repository.dart';
import 'package:football_fixture_tracker/features/fixtures/presentation/providers/fixtures_providers.dart';

const pl = League(id: 2021, name: 'Premier League', code: 'PL');
const cl = League(id: 2001, name: 'Champions League', code: 'CL');
const home = Team(id: 1, name: 'Home FC', shortName: 'Home');
const away = Team(id: 2, name: 'Away FC', shortName: 'Away');

Fixture fixture(int id, League league, {int hour = 15}) => Fixture(
      id: id,
      homeTeam: home,
      awayTeam: away,
      kickoffTime: DateTime(2026, 11, 28, hour),
      status: MatchStatus.scheduled,
      league: league,
    );

class FakeRepository implements FixturesRepository {
  FakeRepository({this.result = const [], this.error});

  List<Fixture> result;
  Object? error;
  final requestedDates = <DateTime>[];

  @override
  Future<List<Fixture>> getFixturesByDate(DateTime localDate) async {
    requestedDates.add(localDate);
    if (error != null) throw error!;
    return result;
  }
}

final today = DateTime(2026, 11, 28);

ProviderContainer makeContainer(FakeRepository repo) => ProviderContainer.test(
      overrides: [
        fixturesRepositoryProvider.overrideWithValue(repo),
        clockProvider.overrideWithValue(() => DateTime(2026, 11, 28, 9, 41)),
      ],
    );

void main() {
  group('selectedDateProvider', () {
    test('defaults to today with the time stripped', () {
      final c = makeContainer(FakeRepository());
      expect(c.read(selectedDateProvider), today);
    });

    test('next/previous/today move by calendar day across month ends', () {
      final c = makeContainer(FakeRepository());
      final n = c.read(selectedDateProvider.notifier);

      n.select(DateTime(2026, 11, 30, 18));
      expect(c.read(selectedDateProvider), DateTime(2026, 11, 30));
      n.next();
      expect(c.read(selectedDateProvider), DateTime(2026, 12, 1));
      n.previous();
      n.previous();
      expect(c.read(selectedDateProvider), DateTime(2026, 11, 29));
      n.today();
      expect(c.read(selectedDateProvider), today);
    });
  });

  group('fixturesByDateProvider', () {
    test('caches results: re-watching a date does not refetch', () async {
      final repo = FakeRepository(result: [fixture(1, pl)]);
      final c = makeContainer(repo);

      final sub = c.listen(fixturesByDateProvider(today), (_, _) {});
      expect(await c.read(fixturesByDateProvider(today).future), hasLength(1));
      sub.close(); // e.g. user swiped to another day
      await Future<void>.delayed(Duration.zero);

      c.listen(fixturesByDateProvider(today), (_, _) {});
      await c.read(fixturesByDateProvider(today).future);

      expect(repo.requestedDates, [today]);
    });

    test('refresh fetches again (pull-to-refresh)', () async {
      final repo = FakeRepository(result: [fixture(1, pl)]);
      final c = makeContainer(repo);
      c.listen(fixturesByDateProvider(today), (_, _) {});
      await c.read(fixturesByDateProvider(today).future);

      repo.result = [fixture(1, pl), fixture(2, pl)];
      final refreshed = await c.refresh(fixturesByDateProvider(today).future);

      expect(refreshed, hasLength(2));
      expect(repo.requestedDates, hasLength(2));
    });

    test('surfaces Failures as AsyncError and does not retry auth errors',
        () async {
      final repo = FakeRepository(error: const UnauthorizedFailure());
      final c = makeContainer(repo);
      c.listen(fixturesByDateProvider(today), (_, _) {});

      await expectLater(
        c.read(fixturesByDateProvider(today).future),
        throwsA(isA<UnauthorizedFailure>()),
      );
      // Riverpod's default retry would refetch in ~200ms; ours must not.
      await Future<void>.delayed(const Duration(milliseconds: 500));

      final state = c.read(fixturesByDateProvider(today));
      expect(state.hasError, isTrue);
      expect(state.error, isA<UnauthorizedFailure>());
      expect(repo.requestedDates, hasLength(1));
    });
  });

  group('fixturesRetry', () {
    test('retries network failures twice with backoff', () {
      expect(fixturesRetry(0, const NetworkFailure()), const Duration(seconds: 2));
      expect(fixturesRetry(1, const NetworkFailure()), const Duration(seconds: 4));
      expect(fixturesRetry(2, const NetworkFailure()), isNull);
    });

    test('never retries rate-limit, auth, or server failures', () {
      expect(fixturesRetry(0, const RateLimitFailure()), isNull);
      expect(fixturesRetry(0, const UnauthorizedFailure()), isNull);
      expect(fixturesRetry(0, const ServerFailure('x')), isNull);
    });
  });

  group('groupedFixturesProvider', () {
    test('groups the selected date by league, preserving kickoff order',
        () async {
      final repo = FakeRepository(result: [
        fixture(1, cl, hour: 12),
        fixture(2, pl, hour: 13),
        fixture(3, cl, hour: 20),
      ]);
      final c = makeContainer(repo);
      c.listen(groupedFixturesProvider, (_, _) {});
      await c.read(fixturesByDateProvider(today).future);

      final grouped = c.read(groupedFixturesProvider).requireValue;
      expect(grouped.keys, [cl, pl]);
      expect(grouped[cl]!.map((f) => f.id), [1, 3]);
      expect(grouped[pl]!.map((f) => f.id), [2]);
    });
  });
}
