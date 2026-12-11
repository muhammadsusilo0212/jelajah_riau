import 'package:flutter/material.dart';

import '../../data/riau_regions.dart';
import '../../models/region.dart';
import '../../theme/app_theme.dart';
import '../../widgets/region_card.dart';

class ExploreTab extends StatefulWidget {
  const ExploreTab({
    super.key,
    required this.onSelectRegion,
  });

  final ValueChanged<Region> onSelectRegion;

  @override
  State<ExploreTab> createState() => _ExploreTabState();
}

class _ExploreTabState extends State<ExploreTab> {
  final _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final normalized = _query.trim().toLowerCase();
    final filtered = normalized.isEmpty
        ? riauRegions
        : riauRegions.where((region) {
            return region.name.toLowerCase().contains(normalized) ||
                region.capital.toLowerCase().contains(normalized) ||
                region.type.toLowerCase().contains(normalized);
          }).toList();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
          child: TextField(
            controller: _searchController,
            onChanged: (value) => setState(() => _query = value),
            decoration: InputDecoration(
              hintText: 'Cari kabupaten/kota',
              hintStyle: const TextStyle(color: AppColors.textMuted),
              prefixIcon: const Icon(Icons.search, color: AppColors.textMuted),
              suffixIcon: _query.isNotEmpty
                  ? IconButton(
                      onPressed: () {
                        _searchController.clear();
                        setState(() => _query = '');
                      },
                      icon: const Icon(Icons.close, color: AppColors.textMuted),
                    )
                  : null,
              filled: true,
              fillColor: AppColors.searchFill,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(28),
                borderSide: BorderSide.none,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(28),
                borderSide: BorderSide.none,
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(28),
                borderSide: const BorderSide(
                  color: AppColors.primaryTeal,
                  width: 1.4,
                ),
              ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 12,
              ),
            ),
          ),
        ),
        Expanded(
          child: filtered.isEmpty
              ? const Center(
                  child: Text(
                    'Kabupaten/kota tidak ditemukan',
                    style: TextStyle(color: AppColors.textMuted),
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  itemCount: filtered.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final region = filtered[index];
                    return RegionCard(
                      region: region,
                      onTap: () => widget.onSelectRegion(region),
                    );
                  },
                ),
        ),
      ],
    );
  }
}
