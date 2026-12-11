/// Enums de dominio con su valor "de cable" (idéntico al enum de PostgreSQL).
///
/// Contrato verificado por `test/shared/enums_sql_contract_test.dart`, que
/// compara estos valores con `supabase/migrations/*_enums_and_reference.sql`.
library;

/// Interfaz común para enums serializables a texto.
abstract interface class WireEnum {
  String get wire;
}

T enumFromWire<T extends WireEnum>(
  List<T> values,
  String? wire, {
  T? fallback,
}) {
  for (final v in values) {
    if (v.wire == wire) return v;
  }
  if (fallback != null) return fallback;
  throw ArgumentError.value(
    wire,
    'wire',
    'Valor desconocido para ${T.toString()}',
  );
}

/// SQL: public.user_mode
enum UserMode implements WireEnum {
  buscoHabitacion('busco_habitacion', 'Busco habitación'),
  buscoRoomie('busco_roomie', 'Busco roomie'),
  ofrezcoHabitacion('ofrezco_habitacion', 'Ofrezco habitación');

  const UserMode(this.wire, this.label);
  @override
  final String wire;
  final String label;

  bool get isSeeker => this != UserMode.ofrezcoHabitacion;
  static UserMode fromWire(String? w) => enumFromWire(values, w);
}

/// SQL: public.subscription_tier
enum SubscriptionTier implements WireEnum {
  free('free', 'Gratis'),
  plus('plus', 'Romie Plus'),
  express('express', 'Romie Express'),
  owner('owner', 'Romie Owner'),
  business('business', 'Romie Business');

  const SubscriptionTier(this.wire, this.label);
  @override
  final String wire;
  final String label;

  bool get isPremium => this != SubscriptionTier.free;
  static SubscriptionTier fromWire(String? w) =>
      enumFromWire(values, w, fallback: free);
}

/// SQL: public.subscription_status
enum SubscriptionStatus implements WireEnum {
  active('active'),
  trialing('trialing'),
  pastDue('past_due'),
  canceled('canceled'),
  expired('expired');

  const SubscriptionStatus(this.wire);
  @override
  final String wire;

  bool get grantsAccess => this == active || this == trialing;
  static SubscriptionStatus fromWire(String? w) =>
      enumFromWire(values, w, fallback: expired);
}

/// SQL: public.daily_schedule
enum DailySchedule implements WireEnum {
  madrugador('madrugador', 'Madrugador(a)'),
  diurno('diurno', 'Diurno'),
  nocturno('nocturno', 'Nocturno'),
  flexible('flexible', 'Flexible');

  const DailySchedule(this.wire, this.label);
  @override
  final String wire;
  final String label;
  static DailySchedule fromWire(String? w) =>
      enumFromWire(values, w, fallback: flexible);
}

/// SQL: public.smoking_habit
enum SmokingHabit implements WireEnum {
  noFumo('no_fumo', 'No fumo'),
  fumoAfuera('fumo_afuera', 'Fumo solo afuera'),
  fumo('fumo', 'Fumo');

  const SmokingHabit(this.wire, this.label);
  @override
  final String wire;
  final String label;
  static SmokingHabit fromWire(String? w) =>
      enumFromWire(values, w, fallback: noFumo);
}

/// SQL: public.guests_frequency
enum GuestsFrequency implements WireEnum {
  nunca('nunca', 'Casi nunca recibo visitas'),
  ocasional('ocasional', 'Visitas ocasionales'),
  frecuente('frecuente', 'Visitas frecuentes');

  const GuestsFrequency(this.wire, this.label);
  @override
  final String wire;
  final String label;
  static GuestsFrequency fromWire(String? w) =>
      enumFromWire(values, w, fallback: ocasional);
}

/// SQL: public.interest_target
enum InterestTarget implements WireEnum {
  profile('profile'),
  listing('listing');

  const InterestTarget(this.wire);
  @override
  final String wire;
  static InterestTarget fromWire(String? w) => enumFromWire(values, w);
}

/// SQL: public.interest_action
enum InterestAction implements WireEnum {
  pass('pass'),
  like('like');

  const InterestAction(this.wire);
  @override
  final String wire;
  static InterestAction fromWire(String? w) => enumFromWire(values, w);
}

/// SQL: public.listing_status
enum ListingStatus implements WireEnum {
  draft('draft', 'Borrador'),
  active('active', 'Activa'),
  paused('paused', 'Pausada'),
  rented('rented', 'Rentada'),
  archived('archived', 'Archivada');

  const ListingStatus(this.wire, this.label);
  @override
  final String wire;
  final String label;
  static ListingStatus fromWire(String? w) =>
      enumFromWire(values, w, fallback: draft);
}

/// SQL: public.room_type
enum RoomType implements WireEnum {
  privada('privada', 'Habitación privada'),
  compartida('compartida', 'Habitación compartida'),
  estudio('estudio', 'Estudio');

  const RoomType(this.wire, this.label);
  @override
  final String wire;
  final String label;
  static RoomType fromWire(String? w) =>
      enumFromWire(values, w, fallback: privada);
}

/// SQL: public.report_target
enum ReportTarget implements WireEnum {
  profile('profile'),
  listing('listing'),
  message('message');

  const ReportTarget(this.wire);
  @override
  final String wire;
  static ReportTarget fromWire(String? w) => enumFromWire(values, w);
}

/// SQL: public.report_reason
enum ReportReason implements WireEnum {
  spam('spam', 'Spam'),
  fraude('fraude', 'Posible fraude'),
  acoso('acoso', 'Acoso o lenguaje ofensivo'),
  contenidoInapropiado('contenido_inapropiado', 'Contenido inapropiado'),
  suplantacion('suplantacion', 'Suplantación de identidad'),
  direccionExpuesta('direccion_expuesta', 'Expone una dirección exacta'),
  otro('otro', 'Otro');

  const ReportReason(this.wire, this.label);
  @override
  final String wire;
  final String label;
  static ReportReason fromWire(String? w) =>
      enumFromWire(values, w, fallback: otro);
}

/// SQL: public.report_status
enum ReportStatus implements WireEnum {
  pending('pending'),
  reviewing('reviewing'),
  resolved('resolved'),
  dismissed('dismissed');

  const ReportStatus(this.wire);
  @override
  final String wire;
  static ReportStatus fromWire(String? w) =>
      enumFromWire(values, w, fallback: pending);
}

/// Catálogo de servicios permitidos (CHECK de listings.amenities).
enum Amenity implements WireEnum {
  wifi('wifi', 'Wi-Fi'),
  agua('agua', 'Agua'),
  luz('luz', 'Luz'),
  gas('gas', 'Gas'),
  lavadora('lavadora', 'Lavadora'),
  cocinaEquipada('cocina_equipada', 'Cocina equipada'),
  estacionamiento('estacionamiento', 'Estacionamiento'),
  seguridad24h('seguridad_24h', 'Seguridad 24 h'),
  gimnasio('gimnasio', 'Gimnasio'),
  roofGarden('roof_garden', 'Roof garden'),
  elevador('elevador', 'Elevador'),
  limpieza('limpieza', 'Limpieza');

  const Amenity(this.wire, this.label);
  @override
  final String wire;
  final String label;
  static Amenity? tryFromWire(String? w) {
    for (final a in values) {
      if (a.wire == w) return a;
    }
    return null;
  }
}
