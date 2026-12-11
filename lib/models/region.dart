/// Represents a regency (Kabupaten) or city (Kota) in Riau Province.
class Region {
  const Region({
    required this.id,
    required this.name,
    required this.type,
    required this.capital,
    required this.latitude,
    required this.longitude,
    required this.description,
    required this.wikipediaUrl,
    required this.phoneNumber,
  });

  final String id;
  final String name;
  final String type; // 'Kota' or 'Kabupaten'
  final String capital;
  final double latitude;
  final double longitude;
  final String description;
  final String wikipediaUrl;
  final String phoneNumber;

  String get subtitle => '$type • $capital';

  String get coordinatesLabel =>
      '${latitude.toStringAsFixed(2)}, ${longitude.toStringAsFixed(2)}';

  String get initial => name.isNotEmpty ? name[0].toUpperCase() : '?';

  Map<String, Object?> toFavoriteMap() {
    return {
      'id': id,
      'name': name,
      'type': type,
      'capital': capital,
    };
  }
}
