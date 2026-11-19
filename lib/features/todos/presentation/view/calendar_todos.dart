import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:table_calendar/table_calendar.dart';
import 'package:zest/core/navigation/home_tabs.dart';
import 'package:zest/core/di/providers.dart';
import 'package:zest/domain/enums/enums.dart';
import 'package:zest/features/todos/presentation/widgets/todos_screen_mixin.dart';
import 'package:zest/features/todos/presentation/widgets/todos_status_tab_bar.dart';
import 'package:zest/features/todos/presentation/widgets/todos_tab_views.dart';
import 'package:zest/features/todos/presentation/widgets/todos_table_calendar.dart';
import 'package:zest/core/constants/app_constants.dart';
import 'package:zest/domain/recurrence/recurrence_service.dart';
import 'package:zest/core/utils/calendar_format_helper.dart';
import 'package:zest/core/utils/responsive_utils.dart';
import 'package:zest/core/widgets/scroll_fab_listener.dart';

/// Calendar tab: day picker plus filtered list for the selected day.
class CalendarTodos extends ConsumerStatefulWidget {
  /// Creates a [CalendarTodos].
  const CalendarTodos({super.key});

  @override
  /// Creates the state for this widget.
  ConsumerState<CalendarTodos> createState() => _CalendarTodosState();
}

class _CalendarTodosState extends ConsumerState<CalendarTodos>
    with
        SingleTickerProviderStateMixin,
        TodosScreenMixin,
        WidgetsBindingObserver {
  /// Focused day.
  DateTime _focusedDay = DateTime.now();

  /// The selected day.
  DateTime? _selectedDay;

  /// Calendar day when selection was last auto-synced to "today".
  ///
  /// Used so resume/tab-enter only jump when the calendar day actually changed.
  late DateTime _calendarDayAtLastSync;

  /// F day.
  DateTime fDay = DateTime.now().subtract(AppConstants.calendarSelectableRange);

  /// L day.
  DateTime lDay = DateTime.now().add(AppConstants.calendarSelectableRange);

  @override
  /// Initializes state when the widget is first inserted.
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final now = DateTime.now();
    _focusedDay = now;
    _selectedDay = now;
    _calendarDayAtLastSync = RecurrenceService.calendarDay(now);
    initializeTodosScreen(
      initialSortOption: ref.read(settingsProvider).calendarSortOption,
      vsync: this,
    );
    setupTodosScreenListeners();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    updateFabVisibility();
  }

  @override
  /// Releases resources when the widget is removed.
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    disposeTodosScreen();
    super.dispose();
  }

  @override
  /// Syncs the calendar when the app returns to the foreground.
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _syncCalendarToTodayIfNeeded();
    }
  }

  /// Jumps to today only when the calendar day changed since last sync.
  void _syncCalendarToTodayIfNeeded() {
    final now = DateTime.now();
    final today = RecurrenceService.calendarDay(now);
    if (isSameDay(_calendarDayAtLastSync, today)) return;

    _calendarDayAtLastSync = today;
    if (isSameDay(_selectedDay, today)) return;

    setState(() {
      _focusedDay = today;
      _selectedDay = today;
    });
  }

  @override
  /// Builds the widget subtree.
  Widget build(BuildContext context) {
    ref.listen<int>(homeTabIndexProvider, (previous, next) {
      if (next == calendarTabIndex && previous != calendarTabIndex) {
        _syncCalendarToTodayIfNeeded();
      }
    });

    final todosState = ref.watch(todosNotifierProvider);

    return PopScope(
      canPop: todosState.isPop,
      onPopInvokedWithResult: handlePopInvoked,
      child: Scaffold(body: SafeArea(child: _buildBody(context, todosState))),
    );
  }

  /// Builds the body widget.
  Widget _buildBody(BuildContext context, TodosState todosState) {
    return Stack(
      children: [
        _buildScrollableContent(context, todosState),
        _buildSelectionActionBar(context, todosState),
      ],
    );
  }

  /// Builds the scrollable content widget.
  Widget _buildScrollableContent(BuildContext context, TodosState todosState) {
    final showArchived = ref.watch(
      settingsProvider.select((s) => s.showArchivedInCalendar),
    );
    final excludeArchived = !showArchived;

    return ScrollFabListener(
      tabController: tabController,
      setFabVisibility: setFabVisible,
      disabled: todosState.isMultiSelectionTodo,
      child: NestedScrollView(
        controller: scrollController,
        headerSliverBuilder: (context, innerBoxIsScrolled) => [
          _buildCalendar(context, excludeArchived),
          TodosStatusTabBar(
            tabController: tabController,
            sortOption: sortOption,
            onSortChanged: _handleSortChanged,
            showArchived: showArchived,
            onShowArchivedChanged: _handleShowArchivedChanged,
          ),
        ],
        body: TodosTabViews(
          config: TodosTabViewsConfig(
            tabController: tabController,
            searchFilter: searchFilter,
            sortOption: sortOption,
            calendar: true,
            selectedDay: _selectedDay,
            excludeArchivedCategories: excludeArchived,
          ),
        ),
      ),
    );
  }

  /// Builds the calendar widget.
  Widget _buildCalendar(BuildContext context, bool excludeArchived) {
    final isMobile = ResponsiveUtils.isMobile(context);
    // Markers read archive flags; watch revision so dots refresh without kill.
    ref.watch(todosNotifierProvider.select((s) => s.todosRevision));
    if (excludeArchived) {
      ref.watch(categoriesNotifierProvider.select((s) => s.categoriesRevision));
    }
    final dayCounts = ref
        .read(todosNotifierProvider.notifier)
        .calendarDayCounts(excludeArchivedCategories: excludeArchived);

    return SliverToBoxAdapter(
      child: Container(
        margin: EdgeInsets.symmetric(
          horizontal: isMobile
              ? AppConstants.spacingS + 2
              : AppConstants.spacingL,
        ),
        child: TodosTableCalendar(
          firstDay: fDay,
          lastDay: lDay,
          focusedDay: _focusedDay,
          selectedDay: _selectedDay,
          calendarFormat: _getCalendarFormat(),
          startingDayOfWeek: _getFirstDayOfWeek(),
          localeLanguageCode: ref.watch(
            appSettingsProvider.select((s) => s.locale.languageCode),
          ),
          dayCounts: dayCounts,
          onDaySelected: _onDaySelected,
          onFormatChanged: (format) {
            _updateCalendarFormat(format);
            setState(() {});
          },
          onPageChanged: (focusedDay) {
            setState(() => _focusedDay = focusedDay);
          },
        ),
      ),
    );
  }

  /// On day selected.
  void _onDaySelected(DateTime selectedDay, DateTime focusedDay) {
    if (!isSameDay(_selectedDay, selectedDay)) {
      setState(() {
        _selectedDay = selectedDay;
        _focusedDay = focusedDay;
      });
    }
  }

  /// First day of week from reactive settings (IndexedStack keeps this tab alive).
  StartingDayOfWeek _getFirstDayOfWeek() {
    final firstDay = ref.watch(settingsProvider.select((s) => s.firstDay));
    return CalendarFormatHelper.startingDayOfWeekFromString(firstDay);
  }

  /// Calendar format from reactive settings.
  CalendarFormat _getCalendarFormat() {
    final format = ref.watch(settingsProvider.select((s) => s.calendarFormat));
    return CalendarFormatHelper.calendarFormatFromString(format);
  }

  /// Persists the Calendar view format.
  Future<void> _updateCalendarFormat(CalendarFormat format) async {
    await ref.writeLiveSettings(
      mutate: (s) => s.calendarFormat =
          CalendarFormatHelper.calendarFormatToString(format),
    );
  }

  /// Persists archived-category visibility on Calendar.
  Future<void> _handleShowArchivedChanged(bool value) async {
    await ref.writeLiveSettings(
      mutate: (s) => s.showArchivedInCalendar = value,
    );
    if (mounted) setState(() {});
  }

  /// Persists the Calendar sort option.
  Future<void> _handleSortChanged(SortOption option) async {
    updateSortOption(option);
    await ref.writeLiveSettings(mutate: (s) => s.calendarSortOption = option);
  }

  /// Builds the selection action bar widget.
  Widget _buildSelectionActionBar(BuildContext context, TodosState todosState) {
    return buildSelectionActionBar(
      isMultiSelection: todosState.isMultiSelectionTodo,
      selectedCount: todosState.selectedTodo.length,
      onTransfer: () => showTodosTransferSheet(context),
      onDelete: () => showDeleteDialog(context),
      onSelectAll: _toggleSelectAll,
      isAllSelected: _areAllSelectedInCurrentTab(),
    );
  }

  /// Are all selected in current tab.
  bool _areAllSelectedInCurrentTab() {
    final excludeArchived = !ref.read(settingsProvider).showArchivedInCalendar;
    return todosNotifier.areAllSelected(
      statusFilter: TodoStatus.fromTabIndex(tabController.index),
      searchQuery: searchFilter,
      selectedDay: _selectedDay,
      excludeArchivedCategories: excludeArchived,
    );
  }

  void _toggleSelectAll() {
    final excludeArchived = !ref.read(settingsProvider).showArchivedInCalendar;
    final allSelected = _areAllSelectedInCurrentTab();
    todosNotifier.selectAll(
      select: !allSelected,
      statusFilter: TodoStatus.fromTabIndex(tabController.index),
      searchQuery: searchFilter,
      selectedDay: _selectedDay,
      excludeArchivedCategories: excludeArchived,
    );
  }
}
