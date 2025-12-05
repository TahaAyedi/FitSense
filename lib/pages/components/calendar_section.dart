import 'package:flutter/material.dart';
import 'package:fitsense/services/meal_service.dart';
import 'package:fitsense/theme/app_colors.dart';

class CalendarSection extends StatefulWidget {
  final DateTime selectedDate;
  final Function(DateTime) onDateSelected;

  const CalendarSection({
    super.key,
    required this.selectedDate,
    required this.onDateSelected,
  });

  @override
  State<CalendarSection> createState() => _CalendarSectionState();
}

class _CalendarSectionState extends State<CalendarSection> {
  late DateTime _currentMonth;
  late Future<Set<String>> _mealLoggedDaysFuture;
  final MealService _mealService = MealService();

  @override
  void initState() {
    super.initState();
    _currentMonth = widget.selectedDate;
    _loadMealDataForMonth();
  }

  @override
  void didUpdateWidget(CalendarSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.selectedDate.month != _currentMonth.month || widget.selectedDate.year != _currentMonth.year) {
      setState(() {
        _currentMonth = widget.selectedDate;
        _loadMealDataForMonth();
      });
    }
  }

  void _loadMealDataForMonth() {
    _mealLoggedDaysFuture = _mealService.getMealLoggedDaysForMonth(
        _currentMonth.year, _currentMonth.month);
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final isCurrentMonth = _currentMonth.year == now.year && _currentMonth.month == now.month;

    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              _getCurrentMonthYear(_currentMonth),
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AppColors.textLight,
              ),
            ),
            Row(
              children: [
                IconButton(
                  icon: const Icon(
                    Icons.arrow_back_ios,
                    size: 18,
                    color: AppColors.textLight,
                  ),
                  onPressed: () {
                    setState(() {
                      _currentMonth = DateTime(
                        _currentMonth.year,
                        _currentMonth.month - 1,
                        1,
                      );
                      _loadMealDataForMonth();
                    });
                  },
                ),
                IconButton(
                  icon: Icon(
                    Icons.arrow_forward_ios,
                    size: 18,
                    color: isCurrentMonth ? Colors.grey : AppColors.textLight,
                  ),
                  onPressed: isCurrentMonth
                      ? null
                      : () {
                          setState(() {
                            _currentMonth = DateTime(
                              _currentMonth.year,
                              _currentMonth.month + 1,
                              1,
                            );
                            _loadMealDataForMonth();
                          });
                        },
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 15),
        FutureBuilder<Set<String>>(
          future: _mealLoggedDaysFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator(color: AppColors.accentGreen));
            }
            final mealLoggedDays = snapshot.data ?? {};
            return _buildMonthlyCalendar(mealLoggedDays);
          },
        ),
      ],
    );
  }

  String _getCurrentMonthYear(DateTime date) {
    final months = [
      'January', 'February', 'March', 'April', 'May', 'June',
      'July', 'August', 'September', 'October', 'November', 'December',
    ];
    return '${months[date.month - 1]} ${date.year}';
  }

  Widget _buildMonthlyCalendar(Set<String> mealLoggedDays) {
    final now = DateTime.now();
    final firstDay = DateTime(_currentMonth.year, _currentMonth.month, 1);
    final lastDay = DateTime(_currentMonth.year, _currentMonth.month + 1, 0);
    final firstWeekday = firstDay.weekday;
    final daysInMonth = lastDay.day;

    final startOffset = (firstWeekday == 7) ? 0 : firstWeekday;

    List<Widget> dayWidgets = [];

    for (int i = 0; i < startOffset; i++) {
      dayWidgets.add(const SizedBox.expand());
    }

    for (int day = 1; day <= daysInMonth; day++) {
      final date = DateTime(_currentMonth.year, _currentMonth.month, day);
      final dateStr = '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
      
      final isToday = date.year == now.year && date.month == now.month && date.day == now.day;
      final isSelected = date.year == widget.selectedDate.year &&
          date.month == widget.selectedDate.month &&
          date.day == widget.selectedDate.day;
      final isFuture = date.isAfter(now);
      final hasMeal = mealLoggedDays.contains(dateStr);

      Color backgroundColor = Colors.transparent;
      Color textColor = AppColors.textLight;

      if (isSelected) {
        backgroundColor = AppColors.accentGreen;
        textColor = AppColors.primaryDark;
      } else if (hasMeal) {
        backgroundColor = AppColors.accentGreen.withOpacity(0.4);
      } else if (isToday) {
        backgroundColor = AppColors.accentGreen.withOpacity(0.3);
      }
      
      if (isFuture) {
        textColor = Colors.grey.withOpacity(0.5);
      }

      dayWidgets.add(
        GestureDetector(
          onTap: isFuture ? null : () => widget.onDateSelected(date),
          child: Stack(
            alignment: Alignment.center,
            children: [
              Container(
                decoration: BoxDecoration(
                  color: backgroundColor,
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              Text(
                '$day',
                style: TextStyle(
                  color: textColor,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                  fontSize: 14,
                ),
              ),
              if (hasMeal && !isSelected)
                Positioned(
                  top: 5,
                  right: 5,
                  child: Container(
                    width: 6,
                    height: 6,
                    decoration: const BoxDecoration(
                      color: Colors.red,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
            ],
          ),
        ),
      );
    }

    const int columnsPerRow = 7;
    List<Widget> rows = [];

    rows.add(
      Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: ['Su', 'Mo', 'Tu', 'We', 'Th', 'Fr', 'Sa']
            .map(
              (day) => Expanded(
            child: Center(
              child: Text(
                day,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                  color: AppColors.textLight,
                ),
              ),
            ),
          ),
        )
            .toList(),
      ),
    );

    for (int i = 0; i < dayWidgets.length; i += columnsPerRow) {
      final dayRow = dayWidgets.sublist(
        i,
        (i + columnsPerRow > dayWidgets.length)
            ? dayWidgets.length
            : i + columnsPerRow,
      );
      while (dayRow.length < columnsPerRow) {
        dayRow.add(const SizedBox.expand());
      }

      rows.add(
        Row(
          children: dayRow
              .map(
                (widget) =>
                Expanded(child: AspectRatio(aspectRatio: 1, child: widget)),
          )
              .toList(),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surfaceDark,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.2),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(children: rows),
    );
  }
}
