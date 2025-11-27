
import 'package:flutter/material.dart';
import 'package:fitsense/theme/app_colors.dart';

class StatsRow extends StatelessWidget {
  final Stream<int> stepCountStream;

  const StatsRow({super.key, required this.stepCountStream});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: StreamBuilder<int>(
            stream: stepCountStream,
            builder: (context, snapshot) {
              final steps = snapshot.data ?? 0;
              final stepsFormatted = steps.toString().replaceAllMapped(
                RegExp(r'\B(?=(\d{3})+(?!\d))'),
                (Match m) => ',',
              );
              return _StatCard(
                icon: Icons.directions_walk,
                title: "Steps Today",
                value: "$stepsFormatted steps",
                color: AppColors.accentCyan.withOpacity(0.2),
                iconColor: AppColors.accentCyan,
              );
            },
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _StatCard(
            icon: Icons.water_drop_outlined,
            title: "Drink Water",
            value: "12 glass",
            color: AppColors.accentBlue.withOpacity(0.2),
            iconColor: AppColors.accentBlue,
          ),
        ),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String value;
  final Color color;
  final Color iconColor;

  const _StatCard({
    required this.icon,
    required this.title,
    required this.value,
    required this.color,
    required this.iconColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: MediaQuery.of(context).size.width * 0.42,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: iconColor, size: 28),
          const SizedBox(height: 10),
          Text(
            title,
            style: const TextStyle(
              fontWeight: FontWeight.w500,
              fontSize: 14,
              color: AppColors.textLight,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: AppColors.textLight,
            ),
          ),
        ],
      ),
    );
  }
}
