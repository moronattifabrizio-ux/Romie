import 'package:supabase_flutter/supabase_flutter.dart';

/// Tipos de fallo de negocio. Los códigos RMxxx los emite la base de datos
/// (ver supabase/migrations/20261209000300_functions_triggers.sql).
enum RomieFailureKind {
  dailyLikeLimitReached,
  premiumRequired,
  underage,
  onboardingIncomplete,
  listingLimitReached,
  invalidTarget,
  forbidden,
  duplicate,
  network,
  unknown,
}

class RomieFailure implements Exception {
  const RomieFailure(this.kind, {this.detail, this.rawMessage});

  final RomieFailureKind kind;

  /// Detalle técnico (p. ej. `EMAIL_NOT_VERIFIED`, `limit=10`).
  final String? detail;
  final String? rawMessage;

  /// Traduce un error de PostgreSQL/PostgREST a un fallo de dominio.
  factory RomieFailure.fromDatabase({
    required String? code,
    String? message,
    String? details,
  }) {
    final kind = switch (code) {
      'RM001' => RomieFailureKind.dailyLikeLimitReached,
      'RM002' => RomieFailureKind.premiumRequired,
      'RM003' => RomieFailureKind.underage,
      'RM004' => RomieFailureKind.onboardingIncomplete,
      'RM005' => RomieFailureKind.listingLimitReached,
      'RM006' => RomieFailureKind.invalidTarget,
      '42501' => RomieFailureKind.forbidden, // RLS / privilegios
      '23505' => RomieFailureKind.duplicate,
      _ => RomieFailureKind.unknown,
    };
    return RomieFailure(kind, detail: details, rawMessage: message);
  }

  factory RomieFailure.fromPostgrest(PostgrestException e) =>
      RomieFailure.fromDatabase(
        code: e.code,
        message: e.message,
        details: e.details?.toString(),
      );

  /// Mensaje listo para mostrar al usuario (español MX).
  String get userMessage => switch (kind) {
    RomieFailureKind.dailyLikeLimitReached => 'Llegaste a tu límite diario de "Me interesa". Vuelve mañana o hazte Premium para tenerlos ilimitados.',
    RomieFailureKind.premiumRequired =>
      'Esta función es parte de Romie Premium.',
    RomieFailureKind.underage =>
      'Romie es solo para personas mayores de 18 años.',
    RomieFailureKind.onboardingIncomplete => switch (detail) {
      'EMAIL_NOT_VERIFIED' => 'Verifica tu correo para continuar.',
      'ADULT_NOT_CONFIRMED' =>
        'Confirma que eres mayor de edad para continuar.',
      'NO_ACTIVE_MODE' => 'Elige al menos una modalidad: busco habitación, busco roomie u ofrezco habitación.',
      'BUDGET_REQUIRED' => 'Indica tu presupuesto mensual para continuar.',
      'TERMS_NOT_ACCEPTED' =>
        'Acepta los Términos y el Aviso de Privacidad para continuar.',
      _ => 'Completa tu perfil para continuar.',
    },
    RomieFailureKind.listingLimitReached =>
      'Alcanzaste el máximo de publicaciones activas de tu plan.',
    RomieFailureKind.invalidTarget =>
      'Esta acción no está disponible para esta publicación.',
    RomieFailureKind.forbidden =>
      'No tienes permiso para realizar esta acción.',
    RomieFailureKind.duplicate => 'Esta acción ya se había registrado.',
    RomieFailureKind.network =>
      'Sin conexión. Revisa tu internet e inténtalo de nuevo.',
    RomieFailureKind.unknown => 'Algo salió mal. Inténtalo de nuevo.',
  };

  @override
  String toString() => 'RomieFailure($kind, detail: $detail, raw: $rawMessage)';
}
