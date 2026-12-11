import 'package:flutter/material.dart';

import '../data/riau_regions.dart';
import '../models/region.dart';
import '../models/user_profile.dart';
import '../services/auth_service.dart';
import '../services/favorites_database.dart';
import 'login_screen.dart';
import 'region_detail_screen.dart';
import 'tabs/explore_tab.dart';
import 'tabs/favorites_tab.dart';
import 'tabs/profile_tab.dart';

class MainShell extends StatefulWidget {
  const MainShell({
    super.key,
    required this.initialUser,
    required this.authService,
    this.favoritesDb,
  });

  final UserProfile initialUser;
  final AuthService authService;
  final FavoritesDatabase? favoritesDb;

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  static const _tabTitles = ['Jelajah Riau', 'Favorit', 'Profil'];

  late final FavoritesDatabase _favoritesDb;
  late UserProfile _user;

  int _selectedIndex = 0;
  List<String> _favoriteIds = [];
  bool _isLoadingFavorites = true;

  @override
  void initState() {
    super.initState();
    _favoritesDb = widget.favoritesDb ?? FavoritesDatabase.instance;
    _user = widget.initialUser;
    _loadFavorites();
  }

  Future<void> _loadFavorites() async {
    try {
      final ids = await _favoritesDb.getOrderedFavoriteIds();
      if (!mounted) return;
      setState(() {
        _favoriteIds = ids;
        _isLoadingFavorites = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _isLoadingFavorites = false);
    }
  }

  Future<void> _openDetail(Region region) async {
    final isFav = _favoriteIds.contains(region.id);
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => RegionDetailScreen(
          region: region,
          initialFavorite: isFav,
          favoritesDb: _favoritesDb,
        ),
      ),
    );
    await _loadFavorites();
  }

  Future<void> _removeFavorite(Region region) async {
    await _favoritesDb.removeFavorite(region.id);
    await _loadFavorites();
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          duration: const Duration(seconds: 2),
          content: Text('${region.name} dihapus dari favorit'),
        ),
      );
  }

  Future<void> _updateDisplayName(String newName) async {
    final updated = await widget.authService.updateDisplayName(newName);
    if (!mounted) return;
    setState(() => _user = updated);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          duration: Duration(seconds: 2),
          content: Text('Nama tampilan diperbarui'),
        ),
      );
  }

  Future<void> _logout() async {
    await widget.authService.logout();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(
        builder: (_) => LoginScreen(authService: widget.authService),
      ),
      (route) => false,
    );
  }

  List<Region> get _favoriteRegions {
    final regionById = {for (final r in riauRegions) r.id: r};
    return _favoriteIds
        .map((id) => regionById[id])
        .whereType<Region>()
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      ExploreTab(onSelectRegion: _openDetail),
      FavoritesTab(
        favorites: _favoriteRegions,
        isLoading: _isLoadingFavorites,
        onSelectRegion: _openDetail,
        onRemoveFavorite: _removeFavorite,
      ),
      ProfileTab(
        user: _user,
        onUpdateName: _updateDisplayName,
        onLogout: _logout,
      ),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text(_tabTitles[_selectedIndex]),
      ),
      body: IndexedStack(
        index: _selectedIndex,
        children: pages,
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) {
          setState(() => _selectedIndex = index);
          if (index == 1) {
            _loadFavorites();
          }
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.explore_outlined),
            selectedIcon: Icon(Icons.explore),
            label: 'Jelajah',
          ),
          NavigationDestination(
            icon: Icon(Icons.favorite_border),
            selectedIcon: Icon(Icons.favorite),
            label: 'Favorit',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Profil',
          ),
        ],
      ),
    );
  }
}
