import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/api_constants.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/utils/date_utils.dart';
import '../../domain/entities/fixture.dart';
import '../providers/fixtures_providers.dart';
import '../widgets/date_selector.dart';
import '../widgets/fixture_card.dart';
import '../widgets/league_header.dart';

class FixturesScreen extends ConsumerWidget {
  const FixturesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selected = ref.watch(selectedDateProvider);
    final today = AppDateUtils.dateOnly(ref.watch(clockProvider)());
    final grouped = ref.watch(groupedFixturesProvider);
    final notifier = ref.read(selectedDateProvider.notifier);

    Future<void> refresh() async {
      try {
        ref.invalidate(fixturesByDateProvider(selected));
        await ref.read(fixturesByDateProvider(selected).future);
      } catch (_) {
        // The error shows up in the provider state, so nothing else to do here.
      }
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Fixtures'),
        actions: [
          if (!AppDateUtils.isSameDay(selected, today))
            IconButton(
              tooltip: 'Jump to today',
              icon: const Icon(Icons.today),
              onPressed: notifier.today,
            ),
        ],
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(52),
          child: DateSelector(),
        ),
      ),
      body: GestureDetector(
        // Swipe left/right to change day.
        onHorizontalDragEnd: (details) {
          final v = details.primaryVelocity ?? 0;
          if (v < -300) notifier.next();
          if (v > 300) notifier.previous();
        },
        child: RefreshIndicator(
          onRefresh: refresh,
          child: switch (grouped) {
            // Data (possibly stale, possibly with a failed refresh on top).
            AsyncValue(hasValue: true, :final value?) => _FixtureList(
                grouped: value,
                staleError: grouped.hasError ? grouped.error : null,
              ),
            AsyncValue(:final error?) => _MessageView(
                icon: Icons.cloud_off_outlined,
                title: "Couldn't load fixtures",
                message: _errorMessage(error),
                action: FilledButton.icon(
                  icon: const Icon(Icons.refresh),
                  label: const Text('Try again'),
                  onPressed: () =>
                      ref.invalidate(fixturesByDateProvider(selected)),
                ),
              ),
            _ => const Center(child: CircularProgressIndicator()),
          },
        ),
      ),
    );
  }
}

String _errorMessage(Object error) {
  // In a browser, a CORS block looks exactly like a network error.
  if (kIsWeb && error is NetworkFailure) {
    return 'The browser blocked the request. football-data.org only allows '
        'http://localhost, so run with --web-hostname=localhost --web-port=80.';
  }
  if (error is UnauthorizedFailure && !ApiConstants.hasApiKey) {
    return 'No API key found. Run the app with '
        '--dart-define-from-file=dart_defines.json';
  }
  return error is Failure ? error.message : 'Something went wrong.';
}

class _FixtureList extends StatelessWidget {
  const _FixtureList({required this.grouped, this.staleError});

  final Map<League, List<Fixture>> grouped;
  final Object? staleError;

  @override
  Widget build(BuildContext context) {
    if (grouped.isEmpty) {
      return const _MessageView(
        icon: Icons.sports_soccer,
        title: 'No fixtures',
        message: 'No matches in the covered competitions on this day.',
      );
    }

    // Flatten into one list of league headers and match cards for a lazy ListView.
    final items = <Object>[
      for (final entry in grouped.entries) ...[entry.key, ...entry.value],
    ];

    return ListView.builder(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.only(bottom: 24),
      itemCount: items.length + (staleError != null ? 1 : 0),
      itemBuilder: (context, index) {
        if (staleError != null) {
          if (index == 0) return _StaleBanner(message: _errorMessage(staleError!));
          index--;
        }
        return switch (items[index]) {
          final League league => LeagueHeader(league: league),
          final Fixture fixture =>
            FixtureCard(key: ValueKey(fixture.id), fixture: fixture),
          _ => const SizedBox.shrink(),
        };
      },
    );
  }
}

class _StaleBanner extends StatelessWidget {
  const _StaleBanner({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      margin: const EdgeInsets.fromLTRB(12, 12, 12, 0),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: scheme.errorContainer,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Icon(Icons.warning_amber_rounded, color: scheme.onErrorContainer),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              "Couldn't refresh. $message",
              style: TextStyle(color: scheme.onErrorContainer),
            ),
          ),
        ],
      ),
    );
  }
}

/// Centered icon + text. Scrollable, so pull-to-refresh still works on it.
class _MessageView extends StatelessWidget {
  const _MessageView({
    required this.icon,
    required this.title,
    required this.message,
    this.action,
  });

  final IconData icon;
  final String title;
  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight),
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 56, color: theme.colorScheme.outline),
                const SizedBox(height: 16),
                Text(title, style: theme.textTheme.titleMedium),
                const SizedBox(height: 8),
                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                if (action != null) ...[const SizedBox(height: 24), action!],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
