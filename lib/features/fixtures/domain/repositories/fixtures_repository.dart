import '../entities/fixture.dart';

abstract interface class FixturesRepository {
  /// All fixtures kicking off on [localDate] in the user's timezone,
  /// sorted by kickoff time.
  ///
  /// Throws a `Failure` (see core/errors/failures.dart) on error.
  Future<List<Fixture>> getFixturesByDate(DateTime localDate);
}
