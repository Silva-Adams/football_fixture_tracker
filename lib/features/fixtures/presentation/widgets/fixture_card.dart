import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/date_formatters.dart';
import '../../domain/entities/fixture.dart';
import 'match_status_badge.dart';
import 'team_crest.dart';

/// One match row:  Home name [crest]   2 - 1 / 15:00   [crest] Away name
class FixtureCard extends StatelessWidget {
  const FixtureCard({super.key, required this.fixture});

  final Fixture fixture;

  @override
  Widget build(BuildContext context) {
    final f = fixture;
    final theme = Theme.of(context);
    final showScore =
        f.status.hasStarted && f.homeScore != null && f.awayScore != null;
    final finished = f.status == MatchStatus.finished;
    final homeWon = finished && showScore && f.homeScore! > f.awayScore!;
    final awayWon = finished && showScore && f.awayScore! > f.homeScore!;

    final kickoff = DateFormatters.kickoff(context, f.kickoffTime);
    final centerText = showScore ? '${f.homeScore} - ${f.awayScore}' : kickoff;

    final centerStyle = showScore
        ? theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w800,
            fontFeatures: const [FontFeature.tabularFigures()],
            color: f.status.isLive ? AppTheme.live : null,
          )
        : theme.textTheme.titleSmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
            // Strike through the time of a match that won't be played as planned.
            decoration: switch (f.status) {
              MatchStatus.postponed ||
              MatchStatus.cancelled =>
                TextDecoration.lineThrough,
              _ => null,
            },
          );

    final semanticLabel = showScore
        ? '${f.homeTeam.name} ${f.homeScore}, ${f.awayTeam.name} ${f.awayScore}'
        : '${f.homeTeam.name} versus ${f.awayTeam.name}, kickoff $kickoff';

    return Card(
      child: Semantics(
        label: semanticLabel,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          child: Row(
            children: [
              Expanded(
                child: _TeamSide(
                  team: f.homeTeam,
                  isWinner: homeWon,
                  alignEnd: true,
                ),
              ),
              SizedBox(
                width: 84,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(centerText, style: centerStyle),
                    if (f.status != MatchStatus.scheduled) ...[
                      const SizedBox(height: 4),
                      MatchStatusBadge(status: f.status),
                    ],
                  ],
                ),
              ),
              Expanded(
                child: _TeamSide(
                  team: f.awayTeam,
                  isWinner: awayWon,
                  alignEnd: false,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TeamSide extends StatelessWidget {
  const _TeamSide({
    required this.team,
    required this.isWinner,
    required this.alignEnd,
  });

  final Team team;
  final bool isWinner;

  /// Home team is right-aligned towards the score; away is left-aligned.
  final bool alignEnd;

  @override
  Widget build(BuildContext context) {
    final name = Flexible(
      child: Text(
        team.shortName,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        textAlign: alignEnd ? TextAlign.end : TextAlign.start,
        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              fontWeight: isWinner ? FontWeight.w700 : FontWeight.w500,
            ),
      ),
    );
    const gap = SizedBox(width: 8);
    final crest = TeamCrest(url: team.crestUrl);

    return ExcludeSemantics(
      child: Row(
        mainAxisAlignment:
            alignEnd ? MainAxisAlignment.end : MainAxisAlignment.start,
        children: alignEnd ? [name, gap, crest] : [crest, gap, name],
      ),
    );
  }
}
