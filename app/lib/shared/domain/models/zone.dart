/// Colonia de CDMX con centroide público (tabla `zones`).
class Zone {
  const Zone({
    required this.id,
    required this.alcaldia,
    required this.colonia,
    required this.slug,
    required this.centroidLat,
    required this.centroidLng,
  });

  final int id;
  final String alcaldia;
  final String colonia;
  final String slug;
  final double centroidLat;
  final double centroidLng;

  String get label => '$colonia, $alcaldia';

  factory Zone.fromJson(Map<String, dynamic> j) => Zone(
    id: (j['id'] as num).toInt(),
    alcaldia: j['alcaldia'] as String,
    colonia: j['colonia'] as String,
    slug: j['slug'] as String,
    centroidLat: (j['centroid_lat'] as num).toDouble(),
    centroidLng: (j['centroid_lng'] as num).toDouble(),
  );

  @override
  bool operator ==(Object other) => other is Zone && other.id == id;
  @override
  int get hashCode => id.hashCode;
}
