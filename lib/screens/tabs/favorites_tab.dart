import 'package:flutter/material.dart';

import '../../models/region.dart';
import '../../theme/app_theme.dart';
import '../../widgets/region_card.dart';

class FavoritesTab extends StatelessWidget {
  const FavoritesTab({
    super.key,
    required this.favorites,
    required this.isLoading,
    required this.onSelectRegion,
    required this.onRemoveFavorite,
  });

  final List<Region> favorites;
  final bool isLoading;
  final ValueChanged<Region> onSelectRegion;
  final ValueChanged<Region> onRemoveFavorite;

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (favorites.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.favorite_border,
                size: 52,
                color: AppColors.textMuted,
              ),
              SizedBox(height: 12),
              Text(
                'Belum ada favorit',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF151C1C),
                ),
              ),
              SizedBox(height: 6),
              Text(
                'Ketuk ikon hati pada halaman detail untuk menyimpan kabupaten/kota ke daftar favorit.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13.5,
                  color: AppColors.textMuted,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      itemCount: favorites.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final region = favorites[index];
        return RegionCard(
          region: region,
          onTap: () => onSelectRegion(region),
          trailing: IconButton(
            tooltip: 'Hapus dari favorit',
            onPressed: () => onRemoveFavorite(region),
            icon: const Icon(
              Icons.favorite,
              color: AppColors.favoritePink,
            ),
          ),
        );
      },
    );
  }
}
