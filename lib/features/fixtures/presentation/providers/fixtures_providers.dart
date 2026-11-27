import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/failures.dart';
import '../../../../core/network/network_providers.dart';
import '../../../../core/utils/date_utils.dart';
import '../../data/datasources/fixtures_remote_data_source.dart';
import '../../data/repositories/fixtures_repository_impl.dart';
import '../../domain/entities/fixture.dart';
import '../../domain/repositories/fixtures_repository.dart';

// ---------------------------------------------------------------------------
// Data layer wiring
// ---------------------------------------------------------------------------

final fixturesRemoteDataSourceProvider = Provider<FixturesRemoteDataSource>(
  (ref) => FixturesRemoteDataSourceImpl(ref.watch(dioProvider)),
);

/// Override this in tests with a fake repository.
final fixturesRepositoryProvider = Provider<FixturesRepository>(
  (ref) => FixturesRepositoryImpl(ref.watch(fixturesRemoteDataSourceProvider)),
);

// ---------------------------------------------------------------------------
// Selected date
// ---------------------------------------------------------------------------

/// Source of "now". Override in tests to pin today's date.
final clockProvider = Provider<DateTime Function()>((ref) => DateTime.now);

/// Today's local date (time stripped), from [clockProvider].
DateTime todayFrom(Ref ref) => AppDateUtils.dateOnly(ref.read(clockProvider)());

/// The day the user is browsing (local, time stripped). Defaults to today.
final selectedDateProvider =
    NotifierProvider<SelectedDateNotifier, DateTime>(SelectedDateNotifier.new);

class SelectedDateNotifier extends Notifier<DateTime> {
  DateTime _clock() => ref.read(clockProvider)();

  @override
  DateTime build() => AppDateUtils.dateOnly(_clock());

  void select(DateTime date) => state = AppDateUtils.dateOnly(date);

  // Uses calendar arithmetic rather than Duration(days: 1), so a
  // daylight-saving change can't land on the wrong day.
  void next() => state = DateTime(state.year, state.month, state.day + 1);

  void previous() => state = DateTime(state.year, state.month, state.day - 1);

  void today() => state = AppDateUtils.dateOnly(_clock());
}

// ---------------------------------------------------------------------------
// Fixtures by date (cached, rate-limit aware)
// ---------------------------------------------------------------------------

/// How long a date's fixtures stay cached after nothing is watching them.
/// Days that are finished barely change, so they're cached longer.
const fixturesCacheTtlPast = Duration(minutes: 30);
const fixturesCacheTtlCurrent = Duration(minutes: 5);

/// While a match on screen is live, refetch this often. The free tier
/// allows 10 requests/min, so one request every 60s is a safe pace.
const liveRefreshInterval = Duration(seconds: 60);

/// Retry only transient network errors, twice, with a short backoff.
/// Never retry 429/403. Retrying would just use up more of the quota.
Duration? fixturesRetry(int retryCount, Object error) {
  if (error is NetworkFailure && retryCount < 2) {
    return Duration(seconds: 2 * (retryCount + 1));
  }
  return null;
}

/// Fixtures for one local calendar day, sorted by kickoff.
///
/// Usage:
///   final date = ref.watch(selectedDateProvider);
///   final fixtures = ref.watch(fixturesByDateProvider(date));
///
/// Pull-to-refresh:
///   await ref.refresh(fixturesByDateProvider(date).future);
final fixturesByDateProvider =
    FutureProvider.autoDispose.family<List<Fixture>, DateTime>(
  (ref, date) async {
    final day = AppDateUtils.dateOnly(date);
    final repository = ref.watch(fixturesRepositoryProvider);

    final fixtures = await repository.getFixturesByDate(day);

    // Keep the result in memory after the screen stops watching it (e.g.
    // swiping between dates), then release it after a TTL. Switching back
    // and forth between days doesn't cost extra API requests.
    final link = ref.keepAlive();
    final isPast = day.isBefore(todayFrom(ref));
    Timer? ttlTimer;
    ref.onCancel(() {
      ttlTimer?.cancel();
      ttlTimer = Timer(
        isPast ? fixturesCacheTtlPast : fixturesCacheTtlCurrent,
        link.close,
      );
    });
    ref.onResume(() => ttlTimer?.cancel());

    // Live scores: refetch periodically while any match is in play.
    if (fixtures.any((f) => f.status.isLive)) {
      final liveTimer = Timer(liveRefreshInterval, ref.invalidateSelf);
      ref.onDispose(liveTimer.cancel);
    }

    ref.onDispose(() => ttlTimer?.cancel());
    return fixtures;
  },
  retry: fixturesRetry,
);

/// Fixtures for the selected date, grouped by competition (in kickoff order of
/// each league's first match). Feeds the LeagueHeader + FixtureCard list.
final groupedFixturesProvider =
    Provider.autoDispose<AsyncValue<Map<League, List<Fixture>>>>((ref) {
  final date = ref.watch(selectedDateProvider);
  return ref.watch(fixturesByDateProvider(date)).whenData(groupByLeague);
});

Map<League, List<Fixture>> groupByLeague(List<Fixture> fixtures) {
  final grouped = <League, List<Fixture>>{};
  for (final f in fixtures) {
    grouped.putIfAbsent(f.league, () => []).add(f);
  }
  return grouped;
}
