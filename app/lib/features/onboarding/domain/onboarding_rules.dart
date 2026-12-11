import 'onboarding_draft.dart';

/// Pasos del onboarding, en orden.
enum OnboardingStep {
  edad('Verifica tu edad'),
  modalidades('¿Qué buscas en Romie?'),
  sobreTi('Cuéntanos de ti'),
  presupuestoZonas('Presupuesto y zonas'),
  habitos('Tus hábitos de convivencia');

  const OnboardingStep(this.title);
  final String title;
}

/// Problemas de validación, con mensaje para el usuario.
enum OnboardingIssue {
  birthDateMissing('Selecciona tu fecha de nacimiento.'),
  underage('Romie es solo para personas mayores de 18 años.'),
  adultNotConfirmed('Confirma que eres mayor de edad.'),
  termsNotAccepted('Acepta los Términos y el Aviso de Privacidad.'),
  noModes('Elige al menos una opción.'),
  nameInvalid('Escribe tu nombre (2 a 40 caracteres).'),
  bioTooLong('Tu descripción puede tener hasta 500 caracteres.'),
  budgetInvalid('Revisa tu rango de presupuesto.'),
  noZones('Elige al menos una zona de interés.'),
  tooManyZones('Puedes elegir hasta 5 zonas.');

  const OnboardingIssue(this.message);
  final String message;
}

/// Reglas del onboarding (espejo de las validaciones del servidor).
abstract final class OnboardingRules {
  static const minAge = 18;
  static const maxZones = 5; // = private.max_profile_zones()
  static const maxBio = 500;

  /// Edad cumplida en [today] (sin depender de zonas horarias).
  static int ageOn(DateTime birthDate, DateTime today) {
    var age = today.year - birthDate.year;
    final hadBirthday =
        today.month > birthDate.month ||
        (today.month == birthDate.month && today.day >= birthDate.day);
    if (!hadBirthday) age--;
    return age;
  }

  static bool isAdult(DateTime birthDate, DateTime today) =>
      ageOn(birthDate, today) >= minAge;

  /// Pasos aplicables: quien solo ofrece habitación no captura presupuesto ni zonas
  /// de búsqueda (su zona es la de su publicación).
  static List<OnboardingStep> stepsFor(OnboardingDraft d) => [
    for (final s in OnboardingStep.values)
      if (s != OnboardingStep.presupuestoZonas || d.isSeeker || d.modes.isEmpty)
        s,
  ];

  static List<OnboardingIssue> validateStep(
    OnboardingStep step,
    OnboardingDraft d,
    DateTime today,
  ) {
    final issues = <OnboardingIssue>[];
    switch (step) {
      case OnboardingStep.edad:
        if (d.birthDate == null) {
          issues.add(OnboardingIssue.birthDateMissing);
        } else if (!isAdult(d.birthDate!, today)) {
          issues.add(OnboardingIssue.underage);
        }
        if (!d.adultConfirmed) issues.add(OnboardingIssue.adultNotConfirmed);
        if (!d.termsAccepted) issues.add(OnboardingIssue.termsNotAccepted);
      case OnboardingStep.modalidades:
        if (d.modes.isEmpty) issues.add(OnboardingIssue.noModes);
      case OnboardingStep.sobreTi:
        final n = d.displayName.trim().length;
        if (n < 2 || n > 40) issues.add(OnboardingIssue.nameInvalid);
        if (d.bio.length > maxBio) issues.add(OnboardingIssue.bioTooLong);
      case OnboardingStep.presupuestoZonas:
        if (!d.isSeeker) break;
        if (d.budgetMin < 0 || d.budgetMax <= 0 || d.budgetMin > d.budgetMax) {
          issues.add(OnboardingIssue.budgetInvalid);
        }
        if (d.zoneIds.isEmpty) issues.add(OnboardingIssue.noZones);
        if (d.zoneIds.length > maxZones) {
          issues.add(OnboardingIssue.tooManyZones);
        }
      case OnboardingStep.habitos:
        break; // todos tienen valor por defecto válido
    }
    return issues;
  }

  /// Valida todos los pasos aplicables (antes de enviar).
  static List<OnboardingIssue> validateAll(OnboardingDraft d, DateTime today) =>
      [for (final s in stepsFor(d)) ...validateStep(s, d, today)];
}
