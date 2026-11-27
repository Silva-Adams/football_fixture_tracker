import '../../domain/entities/fixture.dart';
import 'league_model.dart';
import 'team_model.dart';

/// Parses one entry of the `matches` array from GET /v4/matches.
class FixtureModel extends Fixture {
  const FixtureModel({
    required super.id,
    required super.homeTeam,
    required super.awayTeam,
    required super.kickoffTime,
    required super.status,
    required super.league,
    super.homeScore,
    super.awayScore,
    super.matchday,
  });

  factory FixtureModel.fromJson(Map<String, dynamic> json) {
    final score = json['score'] as Map<String, dynamic>?;
    final fullTime = score?['fullTime'] as Map<String, dynamic>?;

    return FixtureModel(
      id: json['id'] as int,
      homeTeam: TeamModel.fromJson(json['homeTeam'] as Map<String, dynamic>),
      awayTeam: TeamModel.fromJson(json['awayTeam'] as Map<String, dynamic>),
      // utcDate is ISO-8601 with a trailing "Z", so parse() yields a UTC
      // DateTime; toLocal() converts it to the device timezone.
      kickoffTime: DateTime.parse(json['utcDate'] as String).toLocal(),
      status: parseStatus(json['status'] as String?),
      league: LeagueModel.fromJson(
        json['competition'] as Map<String, dynamic>,
        area: json['area'] as Map<String, dynamic>?,
      ),
      // During live matches fullTime holds the current score.
      homeScore: fullTime?['home'] as int?,
      awayScore: fullTime?['away'] as int?,
      matchday: json['matchday'] as int?,
    );
  }

  /// football-data.org statuses:
  /// SCHEDULED, TIMED, IN_PLAY, PAUSED, EXTRA_TIME, PENALTY_SHOOTOUT,
  /// FINISHED, SUSPENDED, POSTPONED, CANCELLED, AWARDED.
  static MatchStatus parseStatus(String? raw) => switch (raw) {
        'SCHEDULED' || 'TIMED' => MatchStatus.scheduled,
        'IN_PLAY' || 'LIVE' || 'EXTRA_TIME' || 'PENALTY_SHOOTOUT' =>
          MatchStatus.live,
        'PAUSED' => MatchStatus.halfTime,
        'FINISHED' => MatchStatus.finished,
        'POSTPONED' => MatchStatus.postponed,
        'SUSPENDED' => MatchStatus.suspended,
        'CANCELLED' => MatchStatus.cancelled,
        'AWARDED' => MatchStatus.awarded,
        _ => MatchStatus.unknown,
      };
}
