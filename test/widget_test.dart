import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:football_fixture_tracker/core/errors/failures.dart';
import 'package:football_fixture_tracker/features/fixtures/domain/entities/fixture.dart';
import 'package:football_fixture_tracker/features/fixtures/domain/repositories/fixtures_repository.dart';
import 'package:football_fixture_tracker/features/fixtures/presentation/providers/fixtures_providers.dart';
import 'package:football_fixture_tracker/features/splash/presentation/screens/splash_screen.dart';
import 'package:football_fixture_tracker/main.dart';

const pl = League(id: 2021, name: 'Premier League', areaName: 'England');
const ars = Team(id: 57, name: 'Arsenal FC', shortName: 'Arsenal');
const che = Team(id: 61, name: 'Chelsea FC', shortName: 'Chelsea');
const liv = Team(id: 64, name: 'Liverpool FC', shortName: 'Liverpool');
const mci = Team(id: 65, name: 'Manchester City FC', shortName: 'Man City');

class FakeRepository implements FixturesRepository {
  List<Fixture> result = [];
  Object? error;
  final requested = <DateTime>[];

  @override
  Future<List<Fixture>> getFixturesByDate(DateTime localDate) async {
    requested.add(localDate);
    if (error != null) throw error!;
    return result;
  }
}

Future<FakeRepository> pumpApp(
  WidgetTester tester, {
  List<Fixture> result = const [],
  Object? error,
}) async {
  final repo = FakeRepository()
    ..result = result
    ..error = error;
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        fixturesRepositoryProvider.overrideWithValue(repo),
        clockProvider.overrideWithValue(() => DateTime(2026, 11, 28, 9)),
      ],
      child: const FootballFixtureApp(showSplash: false),
    ),
  );
  await tester.pumpAndSettle();
  return repo;
}

void main() {
  testWidgets('splash shows first, then fades into fixtures', (tester) async {
    final repo = FakeRepository();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          fixturesRepositoryProvider.overrideWithValue(repo),
          clockProvider.overrideWithValue(() => DateTime(2026, 11, 28, 9)),
        ],
        child: const FootballFixtureApp(),
      ),
    );
    await tester.pump();
    // Let the splash image finish decoding (real async) so its timer starts.
    await tester.runAsync(() => Future<void>.delayed(
          const Duration(milliseconds: 500),
        ));
    expect(find.byType(SplashScreen), findsOneWidget);
    expect(find.text('Today'), findsNothing);

    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    expect(find.byType(SplashScreen), findsNothing);
    expect(find.text('Today'), findsOneWidget);
  });

  testWidgets('shows fixtures grouped under their league', (tester) async {
    await pumpApp(tester, result: [
      Fixture(
        id: 1,
        homeTeam: ars,
        awayTeam: che,
        kickoffTime: DateTime(2026, 11, 28, 12, 30),
        status: MatchStatus.finished,
        league: pl,
        homeScore: 2,
        awayScore: 1,
      ),
      Fixture(
        id: 2,
        homeTeam: liv,
        awayTeam: mci,
        kickoffTime: DateTime(2026, 11, 28, 17, 30),
        status: MatchStatus.scheduled,
        league: pl,
      ),
    ]);

    expect(find.text('Today'), findsOneWidget);
    expect(find.textContaining('Premier League'), findsOneWidget);
    expect(find.text('Arsenal'), findsOneWidget);
    expect(find.text('2 - 1'), findsOneWidget);
    expect(find.text('FT'), findsOneWidget);
    expect(find.text('Liverpool'), findsOneWidget);
    // Scheduled match shows its kickoff time instead of a score.
    expect(find.textContaining('5:30'), findsOneWidget);
  });

  testWidgets('shows empty state when there are no matches', (tester) async {
    await pumpApp(tester);
    expect(find.text('No fixtures'), findsOneWidget);
  });

  testWidgets('shows error with retry', (tester) async {
    final repo = await pumpApp(tester, error: const RateLimitFailure());

    expect(find.text("Couldn't load fixtures"), findsOneWidget);
    expect(find.textContaining('Too many requests'), findsOneWidget);

    repo.error = null;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();

    expect(find.text('No fixtures'), findsOneWidget);
    expect(repo.requested, hasLength(2));
  });

  testWidgets('next-day button changes date and fetches it', (tester) async {
    final repo = await pumpApp(tester);

    await tester.tap(find.byTooltip('Next day'));
    await tester.pumpAndSettle();

    expect(find.text('Tomorrow'), findsOneWidget);
    expect(repo.requested.last, DateTime(2026, 11, 29));

    // "Jump to today" appears once we're off today.
    await tester.tap(find.byTooltip('Jump to today'));
    await tester.pumpAndSettle();
    expect(find.text('Today'), findsOneWidget);
    // Today was cached, so no extra request.
    expect(repo.requested, hasLength(2));
  });
}
