import 'package:material_ui/material_ui.dart';

import '../../domain/entities/fixture.dart';
import 'team_crest.dart';

class LeagueHeader extends StatelessWidget {
  const LeagueHeader({super.key, required this.league});

  final League league;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Semantics(
      header: true,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 6),
        child: Row(
          children: [
            TeamCrest(url: league.emblemUrl, size: 20),
            const SizedBox(width: 10),
            Expanded(
              child: Text.rich(
                TextSpan(
                  text: league.name,
                  style: theme.textTheme.titleSmall
                      ?.copyWith(fontWeight: FontWeight.w700),
                  children: [
                    if (league.areaName != null)
                      TextSpan(
                        text: '  ·  ${league.areaName}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                  ],
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
