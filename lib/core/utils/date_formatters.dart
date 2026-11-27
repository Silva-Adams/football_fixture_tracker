import 'package:material_ui/material_ui.dart';

/// Locale-aware display formatting. Uses MaterialLocalizations, so no `intl`
/// dependency is needed, and kickoff times follow the device's 12/24h setting.
class DateFormatters {
  const DateFormatters._();

  /// e.g. "15:00" or "3:00 PM", depending on the device setting.
  static String kickoff(BuildContext context, DateTime localTime) {
    return MaterialLocalizations.of(context).formatTimeOfDay(
      TimeOfDay.fromDateTime(localTime),
      alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context),
    );
  }

  /// "Today", "Yesterday", "Tomorrow", or e.g. "Sat, Nov 28".
  static String dayLabel(BuildContext context, DateTime day, DateTime today) {
    // Compare as UTC dates so daylight-saving shifts can't skew the count.
    final diff = DateTime.utc(day.year, day.month, day.day)
        .difference(DateTime.utc(today.year, today.month, today.day))
        .inDays;
    return switch (diff) {
      0 => 'Today',
      -1 => 'Yesterday',
      1 => 'Tomorrow',
      _ => MaterialLocalizations.of(context).formatMediumDate(day),
    };
  }
}
