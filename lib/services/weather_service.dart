import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/weather_info.dart';

/// Fetches live weather by geographic coordinates.
///
/// Uses OpenWeather when [openWeatherApiKey] is supplied (via `--dart-define=OPENWEATHER_API_KEY=...`
/// or by setting [_defaultOpenWeatherApiKey]). Falls back to Open-Meteo so live
/// coordinate-based weather works out of the box without requiring an API key.
class WeatherService {
  WeatherService({
    http.Client? client,
    String? openWeatherApiKey,
  })  : _client = client ?? http.Client(),
        _apiKey = openWeatherApiKey ??
            const String.fromEnvironment(
              'OPENWEATHER_API_KEY',
              defaultValue: _defaultOpenWeatherApiKey,
            );

  static const _defaultOpenWeatherApiKey = '';

  final http.Client _client;
  final String _apiKey;

  Future<WeatherInfo> fetchWeather({
    required double latitude,
    required double longitude,
  }) async {
    if (_apiKey.isNotEmpty) {
      final openWeather = await _tryFetchOpenWeather(
        latitude: latitude,
        longitude: longitude,
      );
      if (openWeather != null) {
        return openWeather;
      }
    }

    return _fetchOpenMeteo(latitude: latitude, longitude: longitude);
  }

  Future<WeatherInfo?> _tryFetchOpenWeather({
    required double latitude,
    required double longitude,
  }) async {
    final uri = Uri.https('api.openweathermap.org', '/data/2.5/weather', {
      'lat': latitude.toString(),
      'lon': longitude.toString(),
      'appid': _apiKey,
      'units': 'metric',
      'lang': 'id',
    });

    final response =
        await _client.get(uri).timeout(const Duration(seconds: 10));

    if (response.statusCode != 200) {
      return null;
    }

    final data = jsonDecode(response.body) as Map<String, dynamic>;
    final main = data['main'] as Map<String, dynamic>;
    final wind = (data['wind'] as Map<String, dynamic>?) ?? {};
    final weatherList = data['weather'] as List<dynamic>;
    final weatherItem =
        weatherList.isNotEmpty ? weatherList.first as Map<String, dynamic> : {};

    final rawDesc = (weatherItem['description'] as String?) ?? 'Berawan';
    final capitalized = rawDesc.isNotEmpty
        ? '${rawDesc[0].toUpperCase()}${rawDesc.substring(1)}'
        : 'Berawan';

    return WeatherInfo(
      temperatureCelsius: (main['temp'] as num).toDouble(),
      description: capitalized,
      humidityPercent: (main['humidity'] as num).round(),
      windSpeedMs: ((wind['speed'] as num?) ?? 0).toDouble(),
      conditionGroup: (weatherItem['main'] as String?) ?? 'Clouds',
    );
  }

  Future<WeatherInfo> _fetchOpenMeteo({
    required double latitude,
    required double longitude,
  }) async {
    final uri = Uri.https('api.open-meteo.com', '/v1/forecast', {
      'latitude': latitude.toString(),
      'longitude': longitude.toString(),
      'current':
          'temperature_2m,relative_humidity_2m,wind_speed_10m,weather_code',
      'wind_speed_unit': 'ms',
    });

    final response =
        await _client.get(uri).timeout(const Duration(seconds: 10));

    if (response.statusCode != 200) {
      throw Exception('Gagal memuat data cuaca (${response.statusCode})');
    }

    final data = jsonDecode(response.body) as Map<String, dynamic>;
    final current = data['current'] as Map<String, dynamic>;
    final code = (current['weather_code'] as num?)?.toInt() ?? 3;
    final mapped = _mapWmoCode(code);

    return WeatherInfo(
      temperatureCelsius: (current['temperature_2m'] as num).toDouble(),
      description: mapped.description,
      humidityPercent: (current['relative_humidity_2m'] as num).round(),
      windSpeedMs: (current['wind_speed_10m'] as num).toDouble(),
      conditionGroup: mapped.group,
    );
  }

  static ({String description, String group}) _mapWmoCode(int code) {
    if (code == 0) {
      return (description: 'Cerah', group: 'Clear');
    }
    if (code == 1 || code == 2) {
      return (description: 'Cerah berawan', group: 'PartlyCloudy');
    }
    if (code == 3) {
      return (description: 'Berawan', group: 'Clouds');
    }
    if (code == 45 || code == 48) {
      return (description: 'Berkabut', group: 'Mist');
    }
    if ((code >= 51 && code <= 57) || code == 80) {
      return (description: 'Gerimis', group: 'Drizzle');
    }
    if ((code >= 61 && code <= 67) || (code >= 81 && code <= 82)) {
      return (description: 'Hujan', group: 'Rain');
    }
    if (code >= 95) {
      return (description: 'Badai petir', group: 'Thunderstorm');
    }
    return (description: 'Berawan', group: 'Clouds');
  }
}
