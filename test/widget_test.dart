import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';

import 'package:jelajah_riau/data/riau_regions.dart';
import 'package:jelajah_riau/main.dart';
import 'package:jelajah_riau/models/region.dart';
import 'package:jelajah_riau/screens/main_shell.dart';
import 'package:jelajah_riau/screens/region_detail_screen.dart';
import 'package:jelajah_riau/services/auth_service.dart';
import 'package:jelajah_riau/services/favorites_database.dart';
import 'package:jelajah_riau/services/weather_service.dart';
import 'package:jelajah_riau/utils/validators.dart';
import 'package:jelajah_riau/widgets/region_card.dart';

class _FakeFavoritesDatabase implements FavoritesDatabase {
  final Set<String> _ids = {};

  @override
  Future<Database> get database => throw UnimplementedError();

  @override
  Future<void> addFavorite(Region region) async {
    _ids.add(region.id);
  }

  @override
  Future<Set<String>> getFavoriteIds() async => Set.of(_ids);

  @override
  Future<List<String>> getOrderedFavoriteIds() async => _ids.toList();

  @override
  Future<bool> isFavorite(String regionId) async => _ids.contains(regionId);

  @override
  Future<void> removeFavorite(String regionId) async {
    _ids.remove(regionId);
  }

  @override
  Future<bool> toggleFavorite(Region region) async {
    if (_ids.contains(region.id)) {
      _ids.remove(region.id);
      return false;
    }
    _ids.add(region.id);
    return true;
  }
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('Dataset contains all 12 Riau regions with unique IDs', () {
    expect(riauRegions.length, 12);
    final ids = riauRegions.map((r) => r.id).toSet();
    expect(ids.length, 12);
    expect(riauRegions.any((r) => r.name == 'Bengkalis'), isTrue);
    expect(riauRegions.any((r) => r.name == 'Pekanbaru'), isTrue);
  });

  test('Validators catch invalid email and short passwords', () {
    expect(validateEmail('admin'), 'Format email tidak valid');
    expect(validateEmail(''), 'Email wajib diisi');
    expect(validateEmail('admin@jelajahriau.id'), isNull);

    expect(validatePassword('123'), 'Password minimal 6 karakter');
    expect(validatePassword('admin123'), isNull);

    expect(validateDisplayName('  '), 'Nama wajib diisi');
    expect(validateDisplayName('Budi'), isNull);
  });

  test('WeatherService parses OpenWeather response when API key is provided',
      () async {
    final mockClient = MockClient((request) async {
      expect(request.url.host, 'api.openweathermap.org');
      return http.Response(
        jsonEncode({
          'main': {'temp': 29.4, 'humidity': 78},
          'wind': {'speed': 2.1},
          'weather': [
            {'main': 'Clouds', 'description': 'berawan'},
          ],
        }),
        200,
      );
    });

    final service = WeatherService(
      client: mockClient,
      openWeatherApiKey: 'demo-key',
    );
    final weather = await service.fetchWeather(
      latitude: 1.47,
      longitude: 102.10,
    );

    expect(weather.formattedTemperature, '29°C');
    expect(weather.description, 'Berawan');
    expect(weather.detailSummary, 'Lembap 78% • angin 2,1 m/s');
  });

  test('WeatherService falls back to Open-Meteo when no API key is configured',
      () async {
    final mockClient = MockClient((request) async {
      expect(request.url.host, 'api.open-meteo.com');
      return http.Response(
        jsonEncode({
          'current': {
            'temperature_2m': 30.2,
            'relative_humidity_2m': 74,
            'wind_speed_10m': 1.8,
            'weather_code': 3,
          },
        }),
        200,
      );
    });

    final service = WeatherService(client: mockClient, openWeatherApiKey: '');
    final weather = await service.fetchWeather(
      latitude: 0.51,
      longitude: 101.45,
    );

    expect(weather.formattedTemperature, '30°C');
    expect(weather.description, 'Berawan');
    expect(weather.humidityPercent, 74);
  });

  test('FavoritesDatabase fallback stores and removes favorites', () async {
    final bengkalis = riauRegions.firstWhere((r) => r.id == 'bengkalis');
    final db = FavoritesDatabase.instance;

    expect(await db.isFavorite('bengkalis'), isFalse);
    final added = await db.toggleFavorite(bengkalis);
    expect(added, isTrue);
    expect(await db.isFavorite('bengkalis'), isTrue);
    expect(await db.getOrderedFavoriteIds(), ['bengkalis']);

    await db.removeFavorite('bengkalis');
    expect(await db.isFavorite('bengkalis'), isFalse);
  });

  testWidgets('Login screen validates invalid email format', (tester) async {
    await tester.pumpWidget(JelajahRiauApp(authService: AuthService()));
    await tester.pumpAndSettle();

    expect(find.text('Jelajah Riau'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField).first, 'admin');
    await tester.pump();

    expect(find.text('Format email tidak valid'), findsOneWidget);
  });

  testWidgets(
      'Full user flow: login, search, edit name, logout, and favorites tab',
      (tester) async {
    final authService = AuthService();
    final fakeDb = _FakeFavoritesDatabase();
    final user = await authService.login(
      email: 'admin@jelajahriau.id',
      password: 'admin123',
    );
    final bengkalis = riauRegions.firstWhere((r) => r.id == 'bengkalis');
    await fakeDb.addFavorite(bengkalis);

    await tester.pumpWidget(
      MaterialApp(
        home: MainShell(
          initialUser: user,
          authService: authService,
          favoritesDb: fakeDb,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Pekanbaru'), findsOneWidget);
    expect(find.text('Bengkalis'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'Bengkalis');
    await tester.pump();
    expect(find.widgetWithText(RegionCard, 'Pekanbaru'), findsNothing);
    expect(find.widgetWithText(RegionCard, 'Bengkalis'), findsOneWidget);

    // Switch to Favorit tab and verify Bengkalis is listed, then remove it
    await tester.tap(find.text('Favorit'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(RegionCard, 'Bengkalis'), findsOneWidget);
    await tester.tap(find.byTooltip('Hapus dari favorit'));
    await tester.pumpAndSettle();
    expect(find.text('Belum ada favorit'), findsOneWidget);

    // Switch to Profil tab, edit display name, and logout
    await tester.tap(find.text('Profil'));
    await tester.pumpAndSettle();
    expect(find.text('admin'), findsOneWidget);
    expect(find.text('admin@jelajahriau.id'), findsOneWidget);

    await tester.tap(find.text('Edit nama'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), 'Budi');
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();
    expect(find.text('Budi'), findsOneWidget);

    await tester.tap(find.text('Keluar'));
    await tester.pumpAndSettle();
    expect(find.text('Masuk untuk mulai menjelajah'), findsOneWidget);
  });

  testWidgets('RegionDetailScreen loads weather and toggles favorite',
      (tester) async {
    final fakeDb = _FakeFavoritesDatabase();
    final mockClient = MockClient((_) async {
      return http.Response(
        jsonEncode({
          'current': {
            'temperature_2m': 29.0,
            'relative_humidity_2m': 78,
            'wind_speed_10m': 2.1,
            'weather_code': 3,
          },
        }),
        200,
      );
    });
    final weatherService = WeatherService(
      client: mockClient,
      openWeatherApiKey: '',
    );
    final bengkalis = riauRegions.firstWhere((r) => r.id == 'bengkalis');

    await tester.pumpWidget(
      MaterialApp(
        home: RegionDetailScreen(
          region: bengkalis,
          initialFavorite: false,
          weatherService: weatherService,
          favoritesDb: fakeDb,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('29°C'), findsOneWidget);
    expect(find.text('Berawan'), findsOneWidget);
    expect(find.text('Lembap 78% • angin 2,1 m/s'), findsOneWidget);
    expect(find.text('Wikipedia'), findsOneWidget);
    expect(find.text('Telepon'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.favorite_border));
    await tester.pumpAndSettle();
    expect(await fakeDb.isFavorite('bengkalis'), isTrue);
  });
}
