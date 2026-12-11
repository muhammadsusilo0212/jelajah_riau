import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';

import '../models/region.dart';

/// Persists favorite Riau regions in SQLite on mobile platforms,
/// with automatic [SharedPreferences] fallback on Web and unsupported platforms.
class FavoritesDatabase {
  FavoritesDatabase._();

  static final FavoritesDatabase instance = FavoritesDatabase._();
  static const _dbName = 'jelajah_riau.db';
  static const _tableName = 'favorites';
  static const _webPrefsKey = 'favorite_region_ids_v1';

  Database? _database;
  bool _usePrefsFallback = kIsWeb ||
      (defaultTargetPlatform != TargetPlatform.android &&
          defaultTargetPlatform != TargetPlatform.iOS &&
          defaultTargetPlatform != TargetPlatform.macOS);

  Future<Database> get database async {
    if (_database != null) return _database!;
    final dbDir = await getDatabasesPath();
    final path = p.join(dbDir, _dbName);
    _database = await openDatabase(
      path,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE $_tableName (
            id TEXT PRIMARY KEY,
            name TEXT NOT NULL,
            type TEXT NOT NULL,
            capital TEXT NOT NULL,
            created_at INTEGER NOT NULL
          )
        ''');
      },
    );
    return _database!;
  }

  Future<List<String>> _readPrefsIds() async {
    final prefs = await SharedPreferences.getInstance();
    return List<String>.from(prefs.getStringList(_webPrefsKey) ?? const []);
  }

  Future<void> _writePrefsIds(List<String> ids) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_webPrefsKey, ids);
  }

  Future<T> _runWithFallback<T>({
    required Future<T> Function() sqliteAction,
    required Future<T> Function() prefsAction,
  }) async {
    if (_usePrefsFallback) {
      return prefsAction();
    }
    try {
      return await sqliteAction();
    } catch (_) {
      _usePrefsFallback = true;
      return prefsAction();
    }
  }

  Future<Set<String>> getFavoriteIds() async {
    final ordered = await getOrderedFavoriteIds();
    return ordered.toSet();
  }

  Future<List<String>> getOrderedFavoriteIds() {
    return _runWithFallback(
      sqliteAction: () async {
        final db = await database;
        final rows = await db.query(
          _tableName,
          columns: ['id'],
          orderBy: 'created_at DESC',
        );
        return rows.map((row) => row['id'] as String).toList();
      },
      prefsAction: _readPrefsIds,
    );
  }

  Future<bool> isFavorite(String regionId) {
    return _runWithFallback(
      sqliteAction: () async {
        final db = await database;
        final rows = await db.query(
          _tableName,
          columns: ['id'],
          where: 'id = ?',
          whereArgs: [regionId],
          limit: 1,
        );
        return rows.isNotEmpty;
      },
      prefsAction: () async {
        final ids = await _readPrefsIds();
        return ids.contains(regionId);
      },
    );
  }

  Future<void> addFavorite(Region region) {
    return _runWithFallback(
      sqliteAction: () async {
        final db = await database;
        await db.insert(
          _tableName,
          {
            ...region.toFavoriteMap(),
            'created_at': DateTime.now().millisecondsSinceEpoch,
          },
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      },
      prefsAction: () async {
        final ids = await _readPrefsIds();
        ids.remove(region.id);
        ids.insert(0, region.id);
        await _writePrefsIds(ids);
      },
    );
  }

  Future<void> removeFavorite(String regionId) {
    return _runWithFallback(
      sqliteAction: () async {
        final db = await database;
        await db.delete(
          _tableName,
          where: 'id = ?',
          whereArgs: [regionId],
        );
      },
      prefsAction: () async {
        final ids = await _readPrefsIds();
        ids.remove(regionId);
        await _writePrefsIds(ids);
      },
    );
  }

  /// Toggles favorite status and returns the updated state.
  Future<bool> toggleFavorite(Region region) async {
    final currentlyFav = await isFavorite(region.id);
    if (currentlyFav) {
      await removeFavorite(region.id);
      return false;
    } else {
      await addFavorite(region);
      return true;
    }
  }
}
