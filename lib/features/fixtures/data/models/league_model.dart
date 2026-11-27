import '../../domain/entities/fixture.dart';

/// Parses a football-data.org v4 competition object (plus the sibling `area`).
class LeagueModel extends League {
  const LeagueModel({
    required super.id,
    required super.name,
    super.code,
    super.emblemUrl,
    super.areaName,
  });

  factory LeagueModel.fromJson(
    Map<String, dynamic> competition, {
    Map<String, dynamic>? area,
  }) {
    return LeagueModel(
      id: competition['id'] as int,
      name: competition['name'] as String? ?? 'Unknown competition',
      code: competition['code'] as String?,
      emblemUrl: competition['emblem'] as String?,
      areaName: area?['name'] as String?,
    );
  }
}
