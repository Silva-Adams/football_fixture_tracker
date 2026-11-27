import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/utils/date_formatters.dart';
import '../../../../core/utils/date_utils.dart';
import '../providers/fixtures_providers.dart';

/// ‹  Today  ›   (tap the label to pick any date)
class DateSelector extends ConsumerWidget {
  const DateSelector({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selected = ref.watch(selectedDateProvider);
    final notifier = ref.read(selectedDateProvider.notifier);
    final today = AppDateUtils.dateOnly(ref.watch(clockProvider)());
    final label = DateFormatters.dayLabel(context, selected, today);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Row(
        children: [
          IconButton(
            tooltip: 'Previous day',
            icon: const Icon(Icons.chevron_left),
            onPressed: notifier.previous,
          ),
          Expanded(
            child: TextButton.icon(
              icon: const Icon(Icons.calendar_today_outlined, size: 18),
              label: Text(
                label,
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(fontWeight: FontWeight.w600),
              ),
              onPressed: () async {
                final picked = await showDatePicker(
                  context: context,
                  initialDate: selected,
                  currentDate: today,
                  firstDate: DateTime(today.year - 2),
                  lastDate: DateTime(today.year + 2, 12, 31),
                );
                if (picked != null) notifier.select(picked);
              },
            ),
          ),
          IconButton(
            tooltip: 'Next day',
            icon: const Icon(Icons.chevron_right),
            onPressed: notifier.next,
          ),
        ],
      ),
    );
  }
}
