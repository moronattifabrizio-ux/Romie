import 'package:flutter_test/flutter_test.dart';
import 'package:romie/features/onboarding/domain/onboarding_draft.dart';
import 'package:romie/features/onboarding/domain/onboarding_rules.dart';
import 'package:romie/shared/domain/enums.dart';

void main() {
  final today = DateTime(2026, 12, 11);

  group('Edad', () {
    test('cumple 18 exactamente hoy → adulto', () {
      expect(OnboardingRules.isAdult(DateTime(2008, 12, 11), today), isTrue);
    });
    test('le falta un día para los 18 → menor', () {
      expect(OnboardingRules.isAdult(DateTime(2008, 12, 12), today), isFalse);
      expect(OnboardingRules.ageOn(DateTime(2008, 12, 12), today), 17);
    });
    test('nacido el 29 de febrero', () {
      expect(
        OnboardingRules.ageOn(DateTime(2004, 2, 29), DateTime(2022, 2, 28)),
        17,
      );
      expect(
        OnboardingRules.ageOn(DateTime(2004, 2, 29), DateTime(2022, 3, 1)),
        18,
      );
    });
  });

  group('Paso edad', () {
    test('exige fecha, +18 y términos', () {
      expect(
        OnboardingRules.validateStep(
          OnboardingStep.edad,
          const OnboardingDraft(),
          today,
        ),
        [
          OnboardingIssue.birthDateMissing,
          OnboardingIssue.adultNotConfirmed,
          OnboardingIssue.termsNotAccepted,
        ],
      );
      final minor = OnboardingDraft(
        birthDate: DateTime(2010, 1, 1),
        adultConfirmed: true,
        termsAccepted: true,
      );
      expect(OnboardingRules.validateStep(OnboardingStep.edad, minor, today), [
        OnboardingIssue.underage,
      ]);
    });
  });

  group('Pasos según modalidad', () {
    test('solo anfitrión omite presupuesto y zonas', () {
      const host = OnboardingDraft(modes: {UserMode.ofrezcoHabitacion});
      expect(
        OnboardingRules.stepsFor(host),
        isNot(contains(OnboardingStep.presupuestoZonas)),
      );
      expect(OnboardingRules.stepsFor(host).length, 4);
    });
    test('quien busca (aunque también ofrezca) sí captura presupuesto', () {
      const both = OnboardingDraft(
        modes: {UserMode.ofrezcoHabitacion, UserMode.buscoRoomie},
      );
      expect(
        OnboardingRules.stepsFor(both),
        contains(OnboardingStep.presupuestoZonas),
      );
    });
    test('sin modalidades aún se muestran los 5 pasos', () {
      expect(OnboardingRules.stepsFor(const OnboardingDraft()).length, 5);
    });
  });

  group('Presupuesto y zonas', () {
    const seeker = OnboardingDraft(modes: {UserMode.buscoHabitacion});
    test('exige al menos una zona y máximo 5', () {
      expect(
        OnboardingRules.validateStep(
          OnboardingStep.presupuestoZonas,
          seeker,
          today,
        ),
        [OnboardingIssue.noZones],
      );
      expect(
        OnboardingRules.validateStep(
          OnboardingStep.presupuestoZonas,
          seeker.copyWith(zoneIds: {1, 2, 3, 4, 5, 6}),
          today,
        ),
        [OnboardingIssue.tooManyZones],
      );
    });
    test('rango invertido es inválido', () {
      expect(
        OnboardingRules.validateStep(
          OnboardingStep.presupuestoZonas,
          seeker.copyWith(budgetMin: 9000, budgetMax: 5000, zoneIds: {1}),
          today,
        ),
        [OnboardingIssue.budgetInvalid],
      );
    });
  });

  test('nombre de 1 letra o bio larga son inválidos', () {
    final d = const OnboardingDraft(displayName: ' A ')
        .copyWith(bio: 'x' * 501);
    expect(OnboardingRules.validateStep(OnboardingStep.sobreTi, d, today), [
      OnboardingIssue.nameInvalid,
      OnboardingIssue.bioTooLong,
    ]);
  });
}
