import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_theme.dart';
import '../../domain/entities/fixture.dart';

/// Small pill showing LIVE / HT / FT / PST etc. Renders nothing for
/// scheduled matches (the kickoff time already says enough).
class MatchStatusBadge extends StatelessWidget {
  const MatchStatusBadge({super.key, required this.status});

  final MatchStatus status;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    final (String? label, Color bg, Color fg, String semantic) =
        switch (status) {
      MatchStatus.live => ('LIVE', AppTheme.live, Colors.white, 'Live'),
      MatchStatus.halfTime =>
        ('HT', AppTheme.halfTime, Colors.white, 'Half time'),
      MatchStatus.finished => (
          'FT',
          scheme.surfaceContainerHighest,
          scheme.onSurfaceVariant,
          'Full time',
        ),
      MatchStatus.postponed =>
        ('PST', scheme.errorContainer, scheme.onErrorContainer, 'Postponed'),
      MatchStatus.suspended =>
        ('SUSP', scheme.errorContainer, scheme.onErrorContainer, 'Suspended'),
      MatchStatus.cancelled =>
        ('CANC', scheme.errorContainer, scheme.onErrorContainer, 'Cancelled'),
      MatchStatus.awarded => (
          'AWD',
          scheme.surfaceContainerHighest,
          scheme.onSurfaceVariant,
          'Awarded',
        ),
      MatchStatus.scheduled || MatchStatus.unknown =>
        (null, Colors.transparent, Colors.transparent, ''),
    };

    if (label == null) return const SizedBox.shrink();

    return Semantics(
      label: semantic,
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(4),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (status == MatchStatus.live) ...[
              Container(
                width: 6,
                height: 6,
                decoration:
                    BoxDecoration(color: fg, shape: BoxShape.circle),
              ),
              const SizedBox(width: 4),
            ],
            Text(
              label,
              style: TextStyle(
                color: fg,
                fontSize: 10,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
