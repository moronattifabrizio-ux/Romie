import '../enums.dart';

/// Publicación PÚBLICA de una habitación (tabla `listings`).
///
/// Por diseño NO tiene domicilio ni coordenadas exactas: la ubicación pública
/// es la colonia ([zoneId]) + un radio referencial ([approxRadiusM]).
/// El domicilio vive en [ListingPrivateLocation], visible solo para el dueño.
class Listing {
  const Listing({
    required this.id,
    required this.ownerId,
    required this.title,
    required this.monthlyRent,
    required this.zoneId,
    this.description,
    this.utilitiesIncluded = false,
    this.roomType = RoomType.privada,
    this.furnished = false,
    this.privateBathroom = false,
    this.amenities = const {},
    this.smokingAllowed = false,
    this.petsAllowed = false,
    this.guestsAllowed = true,
    this.houseRules,
    this.approxRadiusM = 800,
    this.availableFrom,
    this.minStayMonths = 6,
    this.currentRoommates = 0,
    this.status = ListingStatus.draft,
    this.isFeatured = false,
    this.photoPaths = const [],
  });

  final String id;
  final String ownerId;
  final String title;
  final String? description;
  final int monthlyRent;
  final bool utilitiesIncluded;
  final RoomType roomType;
  final bool furnished;
  final bool privateBathroom;
  final Set<Amenity> amenities;
  final bool smokingAllowed;
  final bool petsAllowed;
  final bool guestsAllowed;
  final String? houseRules;
  final int zoneId;
  final int approxRadiusM;
  final DateTime? availableFrom;
  final int minStayMonths;
  final int currentRoommates;
  final ListingStatus status;
  final bool isFeatured;

  /// Rutas en Storage ordenadas por `position` (embebido `listing_photos`).
  final List<String> photoPaths;

  factory Listing.fromJson(Map<String, dynamic> j) {
    final photos = [...(j['listing_photos'] as List? ?? const [])]
      ..sort(
        (a, b) => ((a as Map)['position'] as num).compareTo(
          (b as Map)['position'] as num,
        ),
      );
    return Listing(
      id: j['id'] as String,
      ownerId: j['owner_id'] as String,
      title: j['title'] as String,
      description: j['description'] as String?,
      monthlyRent: (j['monthly_rent'] as num).toInt(),
      utilitiesIncluded: j['utilities_included'] as bool? ?? false,
      roomType: RoomType.fromWire(j['room_type'] as String?),
      furnished: j['furnished'] as bool? ?? false,
      privateBathroom: j['private_bathroom'] as bool? ?? false,
      amenities: {
        for (final a in (j['amenities'] as List? ?? const []))
          ?Amenity.tryFromWire(a as String),
      },
      smokingAllowed: j['smoking_allowed'] as bool? ?? false,
      petsAllowed: j['pets_allowed'] as bool? ?? false,
      guestsAllowed: j['guests_allowed'] as bool? ?? true,
      houseRules: j['house_rules'] as String?,
      zoneId: (j['zone_id'] as num).toInt(),
      approxRadiusM: (j['approx_radius_m'] as num?)?.toInt() ?? 800,
      availableFrom: j['available_from'] == null
          ? null
          : DateTime.parse(j['available_from'] as String),
      minStayMonths: (j['min_stay_months'] as num?)?.toInt() ?? 6,
      currentRoommates: (j['current_roommates'] as num?)?.toInt() ?? 0,
      status: ListingStatus.fromWire(j['status'] as String?),
      isFeatured: j['is_featured'] as bool? ?? false,
      photoPaths: [
        for (final p in photos) (p as Map)['storage_path'] as String,
      ],
    );
  }

  /// Columnas que el cliente puede escribir (sin `is_featured` ni `id`).
  Map<String, dynamic> toWriteJson() => {
    'owner_id': ownerId,
    'title': title,
    'description': description,
    'monthly_rent': monthlyRent,
    'utilities_included': utilitiesIncluded,
    'room_type': roomType.wire,
    'furnished': furnished,
    'private_bathroom': privateBathroom,
    'amenities': [for (final a in amenities) a.wire],
    'smoking_allowed': smokingAllowed,
    'pets_allowed': petsAllowed,
    'guests_allowed': guestsAllowed,
    'house_rules': houseRules,
    'zone_id': zoneId,
    'approx_radius_m': approxRadiusM,
    'available_from': availableFrom?.toIso8601String().substring(0, 10),
    'min_stay_months': minStayMonths,
    'current_roommates': currentRoommates,
    'status': status.wire,
  };
}

/// Domicilio exacto (tabla `listing_private_locations`). SOLO el dueño.
class ListingPrivateLocation {
  const ListingPrivateLocation({
    required this.listingId,
    required this.streetAddress,
    this.postalCode,
    this.exactLat,
    this.exactLng,
  });

  final String listingId;
  final String streetAddress;
  final String? postalCode;
  final double? exactLat;
  final double? exactLng;

  factory ListingPrivateLocation.fromJson(Map<String, dynamic> j) =>
      ListingPrivateLocation(
        listingId: j['listing_id'] as String,
        streetAddress: j['street_address'] as String,
        postalCode: j['postal_code'] as String?,
        exactLat: (j['exact_lat'] as num?)?.toDouble(),
        exactLng: (j['exact_lng'] as num?)?.toDouble(),
      );

  Map<String, dynamic> toJson() => {
    'listing_id': listingId,
    'street_address': streetAddress,
    'postal_code': postalCode,
    'exact_lat': exactLat,
    'exact_lng': exactLng,
  };
}
