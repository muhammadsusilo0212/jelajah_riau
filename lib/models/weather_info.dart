/// Weather snapshot fetched from OpenWeather (with Open-Meteo fallback).
class WeatherInfo {
  const WeatherInfo({
    required this.temperatureCelsius,
    required this.description,
    required this.humidityPercent,
    required this.windSpeedMs,
    required this.conditionGroup,
  });

  final double temperatureCelsius;
  final String description;
  final int humidityPercent;
  final double windSpeedMs;
  final String conditionGroup; // e.g. 'Clear', 'Clouds', 'Rain', 'Thunderstorm'

  String get formattedTemperature => '${temperatureCelsius.round()}°C';

  String get formattedWindSpeed =>
      windSpeedMs.toStringAsFixed(1).replaceAll('.', ',');

  String get detailSummary => 'Lembap $humidityPercent% • angin $formattedWindSpeed m/s';
}
