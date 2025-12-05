import 'package:flutter/material.dart';
import 'package:fitsense/theme/app_colors.dart';

class MyAppBar extends StatelessWidget {
  const MyAppBar({super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        IconButton(
          icon: const Icon(
            Icons.notifications_none_rounded,
            color: AppColors.textLight,
          ),
          onPressed: () {},
        ),
        IconButton(
          icon: const Icon(
            Icons.calendar_today_outlined,
            color: AppColors.textLight,
          ),
          onPressed: () {},
        ),
      ],
    );
  }
}
