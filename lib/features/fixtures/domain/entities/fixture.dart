/// Clean, API-agnostic entities used by the domain and presentation layers.
library;

enum MatchStatus {
  scheduled,
  live,
  halfTime,
  finished,
  postponed,
  suspended,
  cancelled,
  awarded,
  unknown;

  bool get isLive => this == live || this == halfTime;
  bool get hasStarted => isLive || this == finished || this == awarded;
}

class Team {
  const Team({
    required this.id,
    required this.name,
    required this.shortName,
    this.tla,
    this.crestUrl,
  });

  final int id;
  final String name;
  final String shortName;

  /// Three-letter abbreviation, e.g. "MUN".
  final String? tla;
  final String? crestUrl;

  @override
  bool operator ==(Object other) => other is Team && other.id == id;

  @override
  int get hashCode => id.hashCode;
}

class League {
  const League({
    required this.id,
    required this.name,
    this.code,
    this.emblemUrl,
    this.areaName,
  });

  final int id;
  final String name;

  /// Competition code, e.g. "PL", "CL".
  final String? code;
  final String? emblemUrl;

  /// Country/region, e.g. "England".
  final String? areaName;

  @override
  bool operator ==(Object other) => other is League && other.id == id;

  @override
  int get hashCode => id.hashCode;
}

class Fixture {
  const Fixture({
    required this.id,
    required this.homeTeam,
    required this.awayTeam,
    required this.kickoffTime,
    required this.status,
    required this.league,
    this.homeScore,
    this.awayScore,
    this.matchday,
  });

  final int id;
  final Team homeTeam;
  final Team awayTeam;

  /// Kickoff in the device's LOCAL timezone (converted from UTC at parse time).
  final DateTime kickoffTime;
  final MatchStatus status;
  final League league;

  /// Null until the match has started.
  final int? homeScore;
  final int? awayScore;
  final int? matchday;

  @override
  bool operator ==(Object other) => other is Fixture && other.id == id;

  @override
  int get hashCode => id.hashCode;
}
