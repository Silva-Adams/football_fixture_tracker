import '../../domain/entities/fixture.dart';

/// Parses a football-data.org v4 team object:
/// `{"id":66,"name":"Manchester United FC","shortName":"Man United","tla":"MUN","crest":"https://..."}`
class TeamModel extends Team {
  const TeamModel({
    required super.id,
    required super.name,
    required super.shortName,
    super.tla,
    super.crestUrl,
  });

  factory TeamModel.fromJson(Map<String, dynamic> json) {
    // Unknown teams (e.g. undecided knockout slots) can arrive with null fields.
    final name = json['name'] as String? ?? 'TBD';
    return TeamModel(
      id: json['id'] as int? ?? 0,
      name: name,
      shortName: json['shortName'] as String? ?? name,
      tla: json['tla'] as String?,
      crestUrl: json['crest'] as String?,
    );
  }
}
