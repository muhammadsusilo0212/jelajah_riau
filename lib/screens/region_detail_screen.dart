import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/region.dart';
import '../models/weather_info.dart';
import '../services/favorites_database.dart';
import '../services/weather_service.dart';
import '../theme/app_theme.dart';

class RegionDetailScreen extends StatefulWidget {
  const RegionDetailScreen({
    super.key,
    required this.region,
    required this.initialFavorite,
    this.weatherService,
    this.favoritesDb,
  });

  final Region region;
  final bool initialFavorite;
  final WeatherService? weatherService;
  final FavoritesDatabase? favoritesDb;

  @override
  State<RegionDetailScreen> createState() => _RegionDetailScreenState();
}

class _RegionDetailScreenState extends State<RegionDetailScreen> {
  late final WeatherService _weatherService;
  late final FavoritesDatabase _favoritesDb;

  late bool _isFavorite;
  WeatherInfo? _weather;
  bool _isLoadingWeather = true;
  String? _weatherError;

  @override
  void initState() {
    super.initState();
    _weatherService = widget.weatherService ?? WeatherService();
    _favoritesDb = widget.favoritesDb ?? FavoritesDatabase.instance;
    _isFavorite = widget.initialFavorite;
    _loadWeather();
  }

  Future<void> _loadWeather() async {
    setState(() {
      _isLoadingWeather = true;
      _weatherError = null;
    });

    try {
      final info = await _weatherService.fetchWeather(
        latitude: widget.region.latitude,
        longitude: widget.region.longitude,
      );
      if (!mounted) return;
      setState(() {
        _weather = info;
        _isLoadingWeather = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _weatherError = 'Gagal memuat cuaca';
        _isLoadingWeather = false;
      });
    }
  }

  Future<void> _toggleFavorite() async {
    final nextState = await _favoritesDb.toggleFavorite(widget.region);
    if (!mounted) return;
    setState(() => _isFavorite = nextState);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          duration: const Duration(seconds: 2),
          content: Text(
            nextState
                ? '${widget.region.name} ditambahkan ke favorit'
                : '${widget.region.name} dihapus dari favorit',
          ),
        ),
      );
  }

  Future<void> _launchExternal(Uri uri, {required String errorLabel}) async {
    try {
      final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!ok && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(errorLabel)),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(errorLabel)),
        );
      }
    }
  }

  IconData _weatherIcon(String conditionGroup) {
    switch (conditionGroup) {
      case 'Clear':
        return Icons.wb_sunny;
      case 'PartlyCloudy':
        return Icons.wb_cloudy;
      case 'Rain':
      case 'Drizzle':
        return Icons.grain;
      case 'Thunderstorm':
        return Icons.thunderstorm;
      case 'Mist':
        return Icons.foggy;
      default:
        return Icons.cloud;
    }
  }

  @override
  Widget build(BuildContext context) {
    final region = widget.region;

    return Scaffold(
      appBar: AppBar(
        title: Text(region.name),
        actions: [
          IconButton(
            tooltip: _isFavorite ? 'Hapus dari favorit' : 'Simpan ke favorit',
            onPressed: _toggleFavorite,
            icon: Icon(
              _isFavorite ? Icons.favorite : Icons.favorite_border,
              color: _isFavorite
                  ? AppColors.favoritePink
                  : const Color(0xFF151C1C),
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: AppColors.lightCyan,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.location_city,
                    size: 36,
                    color: Color(0xFF0A1F1D),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          region.type,
                          style: const TextStyle(
                            fontSize: 13,
                            color: Color(0xFF183633),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          region.name,
                          style: const TextStyle(
                            fontSize: 21,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF0A1F1D),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.surfaceCard,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(
                children: [
                  _InfoRow(
                    icon: Icons.home_outlined,
                    label: 'Ibu kota',
                    value: region.capital,
                  ),
                  const SizedBox(height: 12),
                  _InfoRow(
                    icon: Icons.location_on_outlined,
                    label: 'Koordinat',
                    value: region.coordinatesLabel,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Text(
              region.description,
              style: const TextStyle(
                fontSize: 14,
                height: 1.45,
                color: Color(0xFF3E4747),
              ),
            ),
            const SizedBox(height: 16),
            _buildWeatherCard(),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: FilledButton.tonalIcon(
                    onPressed: () => _launchExternal(
                      Uri.parse(region.wikipediaUrl),
                      errorLabel: 'Tidak dapat membuka halaman Wikipedia',
                    ),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.tonalMint,
                      foregroundColor: const Color(0xFF0F2D2A),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: const StadiumBorder(),
                    ),
                    icon: const Icon(Icons.public, size: 18),
                    label: const Text(
                      'Wikipedia',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton.tonalIcon(
                    onPressed: () => _launchExternal(
                      Uri(scheme: 'tel', path: region.phoneNumber),
                      errorLabel: 'Tidak dapat membuka aplikasi telepon',
                    ),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.tonalMint,
                      foregroundColor: const Color(0xFF0F2D2A),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: const StadiumBorder(),
                    ),
                    icon: const Icon(Icons.call, size: 18),
                    label: const Text(
                      'Telepon',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWeatherCard() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.primaryTeal,
        borderRadius: BorderRadius.circular(16),
      ),
      child: _isLoadingWeather
          ? const Row(
              children: [
                SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.8,
                    color: Colors.white,
                  ),
                ),
                SizedBox(width: 16),
                Text(
                  'Memuat cuaca...',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            )
          : _weatherError != null
              ? Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.cloud_off,
                          color: Colors.white70,
                          size: 28,
                        ),
                        const SizedBox(width: 12),
                        Text(
                          _weatherError!,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 14.5,
                          ),
                        ),
                      ],
                    ),
                    TextButton(
                      onPressed: _loadWeather,
                      style: TextButton.styleFrom(foregroundColor: Colors.white),
                      child: const Text('Coba lagi'),
                    ),
                  ],
                )
              : Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Icon(
                      _weatherIcon(_weather!.conditionGroup),
                      color: Colors.white,
                      size: 46,
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _weather!.formattedTemperature,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 28,
                                  fontWeight: FontWeight.w700,
                                  height: 1.1,
                                ),
                              ),
                              const Spacer(),
                              const Text(
                                'Cuaca saat ini',
                                style: TextStyle(
                                  color: Colors.white70,
                                  fontSize: 11.5,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text(
                            _weather!.description,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 14.5,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            _weather!.detailSummary,
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 12.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Icon(icon, color: AppColors.primaryTeal, size: 22),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontSize: 11.5,
                  color: AppColors.textMuted,
                ),
              ),
              const SizedBox(height: 1),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF151C1C),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
