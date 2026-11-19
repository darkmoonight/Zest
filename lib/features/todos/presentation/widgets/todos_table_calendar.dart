import 'package:iconsax_plus/iconsax_plus.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:table_calendar/table_calendar.dart';
import 'package:zest/core/constants/app_constants.dart';
import 'package:zest/core/utils/responsive_utils.dart';
import 'package:zest/i18n/tr.dart';

/// Schedule [TableCalendar] with a custom header and event-count markers.
///
/// Hides table_calendar's built-in header so we never need
/// `package:flutter/material.dart`: its chevrons/format button use legacy
/// [InkWell], which cannot see `material_ui` [Material].
class TodosTableCalendar extends StatefulWidget {
  /// Creates the calendar section.
  const TodosTableCalendar({
    super.key,
    required this.firstDay,
    required this.lastDay,
    required this.focusedDay,
    required this.selectedDay,
    required this.calendarFormat,
    required this.startingDayOfWeek,
    required this.localeLanguageCode,
    required this.dayCounts,
    required this.onDaySelected,
    required this.onPageChanged,
    required this.onFormatChanged,
  });

  /// First selectable day.
  final DateTime firstDay;

  /// Last selectable day.
  final DateTime lastDay;

  /// Currently focused calendar page day.
  final DateTime focusedDay;

  /// Selected day for highlighting (may differ from [focusedDay]).
  final DateTime? selectedDay;

  /// Visible calendar format.
  final CalendarFormat calendarFormat;

  /// First day of the week.
  final StartingDayOfWeek startingDayOfWeek;

  /// Locale language code for title and table_calendar.
  final String localeLanguageCode;

  /// Map of calendar-day → todo count for markers.
  final Map<DateTime, int> dayCounts;

  /// Called when a day is selected.
  final void Function(DateTime selected, DateTime focused) onDaySelected;

  /// Called when the visible page changes.
  final void Function(DateTime focused) onPageChanged;

  /// Called when the user cycles the format.
  final void Function(CalendarFormat format) onFormatChanged;

  @override
  State<TodosTableCalendar> createState() => _TodosTableCalendarState();
}

class _TodosTableCalendarState extends State<TodosTableCalendar> {
  PageController? _pageController;

  static const _formats = <CalendarFormat, String>{
    CalendarFormat.month: 'month',
    CalendarFormat.twoWeeks: 'two_week',
    CalendarFormat.week: 'week',
  };

  void _cycleFormat() {
    final keys = _formats.keys.toList();
    final next = (keys.indexOf(widget.calendarFormat) + 1) % keys.length;
    widget.onFormatChanged(keys[next]);
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final title = DateFormat.yMMMM(widget.localeLanguageCode)
        .format(widget.focusedDay);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppConstants.spacingXS,
            vertical: AppConstants.spacingXS,
          ),
          child: Row(
            children: [
              IconButton(
                onPressed: () => _pageController?.previousPage(
                  duration: AppConstants.animationDuration,
                  curve: Curves.easeOut,
                ),
                icon: Icon(
                  IconsaxPlusLinear.arrow_left_1,
                  color: colorScheme.onSurface,
                  size: AppConstants.iconSizeMedium,
                ),
              ),
              Expanded(
                child: Text(
                  title,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: ResponsiveUtils.getResponsiveFontSize(
                      context,
                      16,
                    ),
                    fontWeight: FontWeight.w600,
                    color: colorScheme.onSurface,
                  ),
                ),
              ),
              InkWell(
                onTap: _cycleFormat,
                borderRadius: BorderRadius.circular(
                  AppConstants.borderRadiusCompact,
                ),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppConstants.spacingS + 2,
                    vertical: AppConstants.spacingXS + 2,
                  ),
                  decoration: BoxDecoration(
                    border: Border.all(
                      color: colorScheme.primary.withValues(alpha: 0.5),
                      width: AppConstants.borderWidthThin,
                    ),
                    borderRadius: BorderRadius.circular(
                      AppConstants.borderRadiusCompact,
                    ),
                  ),
                  child: Text(
                    _formats[widget.calendarFormat]!.tr,
                    style: TextStyle(
                      fontSize: ResponsiveUtils.getResponsiveFontSize(
                        context,
                        13,
                      ),
                      color: colorScheme.primary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ),
              IconButton(
                onPressed: () => _pageController?.nextPage(
                  duration: AppConstants.animationDuration,
                  curve: Curves.easeOut,
                ),
                icon: Icon(
                  IconsaxPlusLinear.arrow_right_3,
                  color: colorScheme.onSurface,
                  size: AppConstants.iconSizeMedium,
                ),
              ),
            ],
          ),
        ),
        TableCalendar(
          headerVisible: false,
          firstDay: widget.firstDay,
          lastDay: widget.lastDay,
          focusedDay: widget.focusedDay,
          selectedDayPredicate: (day) => isSameDay(widget.selectedDay, day),
          calendarFormat: widget.calendarFormat,
          startingDayOfWeek: widget.startingDayOfWeek,
          weekendDays: const [DateTime.sunday],
          locale: widget.localeLanguageCode,
          availableCalendarFormats: {
            for (final e in _formats.entries) e.key: e.value.tr,
          },
          calendarBuilders: CalendarBuilders(
            markerBuilder: (context, day, events) {
              final key = DateTime(day.year, day.month, day.day);
              final countTodos = widget.dayCounts[key] ?? 0;
              if (countTodos == 0) return const SizedBox.shrink();

              return Positioned(
                bottom: 1,
                child: Container(
                  width: 16,
                  height: 16,
                  decoration: BoxDecoration(
                    color: colorScheme.tertiary,
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: Text(
                      '$countTodos',
                      style: TextStyle(
                        color: colorScheme.onTertiary,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
          calendarStyle: CalendarStyle(
            todayDecoration: BoxDecoration(
              color: colorScheme.primaryContainer,
              shape: BoxShape.circle,
            ),
            selectedDecoration: BoxDecoration(
              color: colorScheme.primary,
              shape: BoxShape.circle,
            ),
            todayTextStyle: TextStyle(
              color: colorScheme.onPrimaryContainer,
              fontWeight: FontWeight.w600,
            ),
            selectedTextStyle: TextStyle(
              color: colorScheme.onPrimary,
              fontWeight: FontWeight.w600,
            ),
            weekendTextStyle: TextStyle(color: colorScheme.error),
            outsideDaysVisible: false,
          ),
          daysOfWeekStyle: DaysOfWeekStyle(
            weekdayStyle: TextStyle(
              color: colorScheme.onSurfaceVariant,
              fontWeight: FontWeight.w600,
              fontSize: ResponsiveUtils.getResponsiveFontSize(context, 12),
            ),
            weekendStyle: TextStyle(
              color: colorScheme.error.withValues(alpha: 0.7),
              fontWeight: FontWeight.w600,
              fontSize: ResponsiveUtils.getResponsiveFontSize(context, 12),
            ),
          ),
          onDaySelected: widget.onDaySelected,
          onFormatChanged: widget.onFormatChanged,
          onPageChanged: widget.onPageChanged,
          onCalendarCreated: (controller) => _pageController = controller,
        ),
      ],
    );
  }
}
