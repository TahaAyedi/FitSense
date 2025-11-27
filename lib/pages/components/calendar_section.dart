
import 'package:flutter/material.dart';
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

  @override
  void initState() {
    super.initState();
    _currentMonth = widget.selectedDate;
  }

  @override
  Widget build(BuildContext context) {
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
                    });
                  },
                ),
                IconButton(
                  icon: const Icon(
                    Icons.arrow_forward_ios,
                    size: 18,
                    color: AppColors.textLight,
                  ),
                  onPressed: () {
                    setState(() {
                      _currentMonth = DateTime(
                        _currentMonth.year,
                        _currentMonth.month + 1,
                        1,
                      );
                    });
                  },
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 15),
        _buildMonthlyCalendar(),
      ],
    );
  }

  String _getCurrentMonthYear(DateTime date) {
    final months = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];
    return '${months[date.month - 1]} ${date.year}';
  }

  Widget _buildMonthlyCalendar() {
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
      final isToday =
          day == now.day &&
              _currentMonth.month == now.month &&
              _currentMonth.year == now.year;
      final isSelected = day == widget.selectedDate.day &&
          _currentMonth.month == widget.selectedDate.month &&
          _currentMonth.year == widget.selectedDate.year;

      dayWidgets.add(
        GestureDetector(
          onTap: () => widget.onDateSelected(date),
          child: Container(
            decoration: BoxDecoration(
              color: isSelected
                  ? AppColors.accentGreen
                  : (isToday ? AppColors.accentGreen.withOpacity(0.3) : Colors.transparent),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Center(
              child: Text(
                '$day',
                style: TextStyle(
                  color: isSelected ? AppColors.primaryDark : AppColors.textLight,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                  fontSize: 14,
                ),
              ),
            ),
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
