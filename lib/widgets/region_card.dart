import 'package:flutter/material.dart';

import '../models/region.dart';
import '../theme/app_theme.dart';

/// Shared list card for displaying a Riau regency or city.
class RegionCard extends StatelessWidget {
  const RegionCard({
    super.key,
    required this.region,
    required this.onTap,
    this.trailing,
  });

  final Region region;
  final VoidCallback onTap;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surfaceCard,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              CircleAvatar(
                radius: 20,
                backgroundColor: AppColors.lightCyan,
                child: Text(
                  region.initial,
                  style: const TextStyle(
                    color: Color(0xFF0A2E2B),
                    fontWeight: FontWeight.w700,
                    fontSize: 16,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      region.name,
                      style: const TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF151C1C),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      region.subtitle,
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              ?trailing,
            ],
          ),
        ),
      ),
    );
  }
}
