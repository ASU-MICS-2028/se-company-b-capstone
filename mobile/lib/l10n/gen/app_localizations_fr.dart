// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for French (`fr`).
class AppLocalizationsFr extends AppLocalizations {
  AppLocalizationsFr([String locale = 'fr']) : super(locale);

  @override
  String get appTitle => 'Nkenten AutoCare';

  @override
  String get errorGeneric => 'Une erreur s\'est produite. Veuillez réessayer.';

  @override
  String get commonDone => 'Terminé';

  @override
  String get comfortButtonLabel => 'Réglages de confort';

  @override
  String get comfortSheetTitle => 'Rendez l\'application confortable';

  @override
  String get comfortSheetSubtitle => 'Modifiez-les à tout moment dans Compte.';

  @override
  String get comfortLargerText => 'Gros caractères';

  @override
  String get comfortLargerTextHint => 'Agrandit tous les mots';

  @override
  String get comfortHighContrast => 'Contraste élevé';

  @override
  String get comfortHighContrastHint =>
      'Texte plus foncé et contours plus marqués';

  @override
  String get comfortReadAloud => 'Lire les écrans à voix haute';

  @override
  String get comfortReadAloudHint =>
      'Touchez le haut-parleur d\'un écran pour l\'écouter';

  @override
  String get comfortReduceMotion => 'Réduire les animations';

  @override
  String get comfortReduceMotionHint =>
      'Pas d\'animations, seulement des messages';

  @override
  String get comfortDarkMode => 'Mode sombre';

  @override
  String get comfortDarkModeHint => 'Plus doux pour les yeux la nuit';

  @override
  String get comfortLanguage => 'Langue';

  @override
  String get comfortLanguageSystem => 'Réglage du téléphone';

  @override
  String get comfortLanguageEnglish => 'English';

  @override
  String get comfortLanguageFrench => 'Français';

  @override
  String commonDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count jours',
      one: '$count jour',
    );
    return '$_temp0';
  }

  @override
  String get serviceTileEngineOilAndFilter => 'Huile et filtre';

  @override
  String get serviceHistoryEngineOilAndFilter => 'Huile moteur et filtre';

  @override
  String get serviceTyreRotation => 'Permutation des pneus';

  @override
  String get serviceBrakeInspection => 'Contrôle des freins';

  @override
  String get serviceCabinAirFilter => 'Filtre d\'habitacle';

  @override
  String get serviceEngineAirFilter => 'Filtre à air du moteur';

  @override
  String get serviceBrakeFluid => 'Liquide de frein';

  @override
  String get serviceTileEngineOil => 'Huile moteur seule';

  @override
  String get serviceHistoryEngineOil => 'Huile moteur';

  @override
  String get serviceOther => 'Autre entretien';

  @override
  String get reminderStateOk => 'À jour';

  @override
  String get reminderStateApproaching => 'Bientôt dû';

  @override
  String get reminderStateOverdue => 'En retard';

  @override
  String get reminderStateUnknown => 'Inconnu';

  @override
  String get powertrainPetrol => 'Essence';

  @override
  String get powertrainDiesel => 'Diesel';

  @override
  String get powertrainHybrid => 'Hybride';

  @override
  String get powertrainPlugInHybrid => 'Hybride rechargeable';

  @override
  String get powertrainElectric => 'Électrique';

  @override
  String get bodyStyleSedan => 'Berline';

  @override
  String get bodyStyleHatchback => 'Compacte';

  @override
  String get bodyStyleSuv => 'SUV';

  @override
  String get bodyStyleOther => 'Autre';

  @override
  String get commonDontKnow => 'Je ne sais pas';

  @override
  String get sourceMarketUs => 'États-Unis';

  @override
  String get sourceMarketCa => 'Canada';

  @override
  String get sourceMarketGh => 'Ghana';

  @override
  String get sourceMarketOther => 'Autre';

  @override
  String get drivingConditionNormal => 'Routes normales';

  @override
  String get drivingConditionDusty =>
      'Surtout des routes poussiéreuses ou en terre';

  @override
  String get drivingConditionSpecialUse => 'Charges lourdes ou remorquage';

  @override
  String vehicleTypeSedan(String powertrain) {
    return 'Berline $powertrain';
  }

  @override
  String vehicleTypeHatchback(String powertrain) {
    return 'Compacte $powertrain';
  }

  @override
  String vehicleTypeSuv(String powertrain) {
    return 'SUV $powertrain';
  }

  @override
  String get errorNetwork => 'Impossible de joindre le serveur';

  @override
  String get errorAccountExistsEmail => 'Un compte existe déjà avec cet e-mail';

  @override
  String get errorAccountExistsPhone =>
      'Un compte existe déjà avec ce numéro de téléphone';

  @override
  String get errorCannotSnoozeOverdue =>
      'Les rappels en retard ne peuvent pas être reportés.';

  @override
  String get errorForbidden => 'Vous n\'avez pas accès à cet élément';

  @override
  String get errorFutureDate => 'La date ne peut pas être dans le futur.';

  @override
  String get errorFutureReading =>
      'Le relevé du compteur ne peut pas être dans le futur';

  @override
  String get errorInvalidCredentials =>
      'E-mail, numéro de téléphone ou mot de passe incorrect';

  @override
  String get errorNotAMinderVehicle =>
      'Cette voiture n\'utilise pas le Maintenance Minder.';

  @override
  String get errorNotFound => 'Élément introuvable.';

  @override
  String get errorSnoozeTooLong => 'Le report est limité à 30 jours.';

  @override
  String get errorUnauthorized => 'Connectez-vous pour continuer';

  @override
  String get errorUnknownCatalogueId => 'Modèle de voiture introuvable.';

  @override
  String get errorUnsupportedService =>
      'Ce service n\'est pas encore pris en charge.';

  @override
  String get errorUnknownNeighbourhood =>
      'Nous ne connaissons pas encore ce quartier.';

  @override
  String get errorValidation => 'Vérifiez les informations et réessayez.';

  @override
  String get vehicleOdometerNotSet => 'Compteur non renseigné';

  @override
  String get odometerErrorEmpty => 'Saisissez le kilométrage du compteur';

  @override
  String get odometerErrorNegative => 'Le compteur ne peut pas être négatif';

  @override
  String get odometerErrorRange =>
      'Saisissez un nombre entier de kilomètres entre 0 et 1 000 000';

  @override
  String get serviceLogOdometerErrorNegative => 'Saisissez 0 ou plus.';

  @override
  String get serviceLogOdometerErrorWhole =>
      'Saisissez un nombre entier de kilomètres.';

  @override
  String get serviceLogOdometerErrorRange =>
      'Saisissez un nombre entre 0 et 1 000 000 km.';

  @override
  String get errorNoServiceSelected =>
      'Choisissez au moins un entretien pour continuer.';

  @override
  String get errorMissingMakeModel => 'Saisissez la marque et le modèle';

  @override
  String errorYearOutOfRange(String latest) {
    return 'Choisissez une année de modèle entre 1980 et $latest';
  }

  @override
  String get errorSnoozeDateInPast => 'Choisissez une date future.';

  @override
  String get errorMissingDashboardCode =>
      'Saisissez un code du tableau de bord.';

  @override
  String get commonRetry => 'Réessayer';

  @override
  String get commonReview => 'Vérifier';

  @override
  String get statusScheduleUnknown => 'Calendrier inconnu';

  @override
  String get tagAssessed => 'Évalué par Nkenten';

  @override
  String get tagSelfReported => 'Autodéclaré, non vérifié';

  @override
  String get tagPending => 'Évaluation en attente';

  @override
  String get tagDemo => 'DÉMO';

  @override
  String get tagUnavailable => 'Indisponible';

  @override
  String get tagSuspended => 'Suspendu';

  @override
  String get navGarage => 'Garage';

  @override
  String get navMechanics => 'Mécaniciens';

  @override
  String get navAccount => 'Compte';

  @override
  String get homeTagline =>
      'Suivez l\'entretien, recevez des rappels et trouvez des mécaniciens évalués.';

  @override
  String syncNeedsAttention(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count entretiens enregistrés doivent être confirmés.',
      one:
          '$count entretien enregistré doit être confirmé avant de pouvoir se synchroniser.',
    );
    return '$_temp0';
  }

  @override
  String get syncInProgress => 'Synchronisation des modifications…';

  @override
  String syncPending(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count entretiens enregistrés sur votre téléphone. Ils se synchroniseront dès que vous serez de nouveau en ligne.',
      one:
          '$count entretien enregistré sur votre téléphone. Il se synchronisera dès que vous serez de nouveau en ligne.',
    );
    return '$_temp0';
  }

  @override
  String get syncNow => 'Synchroniser';

  @override
  String get authCreateAccountTitle => 'Créer un compte';

  @override
  String get authSignupSubtitle => 'Nous ne demandons que l\'essentiel.';

  @override
  String get authLogIn => 'Se connecter';

  @override
  String get authYourName => 'Votre nom';

  @override
  String get authEnterName => 'Saisissez votre nom';

  @override
  String get authEmailOrPhone => 'E-mail ou numéro de téléphone';

  @override
  String get authContactHelper => 'ex. 024 123 4567 ou +233 24 123 4567';

  @override
  String get authEnterContact =>
      'Saisissez un e-mail ou un numéro de téléphone';

  @override
  String get authInvalidEmail => 'Saisissez une adresse e-mail valide';

  @override
  String get authInvalidPhone => 'Saisissez un numéro de téléphone valide';

  @override
  String get authPassword => 'Mot de passe';

  @override
  String get authPasswordHelper => 'Au moins 8 caractères';

  @override
  String get authShowPassword => 'Afficher le mot de passe';

  @override
  String get authHidePassword => 'Masquer le mot de passe';

  @override
  String get authPasswordTooShort =>
      'Le mot de passe doit contenir au moins 8 caractères';

  @override
  String get authCreateAccountButton => 'Créer le compte';

  @override
  String get authAlreadyRegistered => 'Déjà inscrit ? ';

  @override
  String get welcomeHeadline =>
      'Le carnet de votre voiture, et un mécanicien de confiance';

  @override
  String get welcomeSubtitle =>
      'Sachez ce qui est à faire et pourquoi. Trouvez des mécaniciens vérifiés par Nkenten.';

  @override
  String get welcomeGetStarted => 'Commencer';

  @override
  String get accountComfortHeading => 'CONFORT';

  @override
  String get accountDataHeading => 'VOS DONNÉES';

  @override
  String get accountWhatWeStore => 'Ce que nous conservons';

  @override
  String get accountWhatWeStoreBody =>
      'Nous conservons les informations de votre compte, vos voitures, votre kilométrage et vos entretiens pour vous dire ce qui est à faire et pourquoi. Votre position n\'est utilisée que pendant la recherche de mécaniciens à proximité.';

  @override
  String get accountDeleteData => 'Demander la suppression de vos données';

  @override
  String get accountDeleteDataBody =>
      'La suppression de vos données efface votre compte, vos voitures, vos entretiens et vos photos. Contactez l\'assistance Nkenten depuis l\'e-mail ou le numéro de téléphone enregistré pour la finaliser.';

  @override
  String get accountLogOut => 'Se déconnecter';

  @override
  String get commonClose => 'Fermer';

  @override
  String get accountWhatWeStoreSummary =>
      'Les dossiers de votre voiture. Position uniquement pendant la recherche.';

  @override
  String get accountDeleteDataSummary =>
      'Supprime votre compte, vos photos et vos dossiers';

  @override
  String accountCreatedTitle(String name) {
    return 'C\'est parti, $name !';
  }

  @override
  String get accountCreatedTitleNoName => 'C\'est parti !';

  @override
  String get accountCreatedBody =>
      'Votre compte est prêt. Ajoutez maintenant votre voiture et nous vous dirons ce qui est à faire et pourquoi.';

  @override
  String get commonContinue => 'Continuer';

  @override
  String get loginResetTitle => 'Réinitialiser votre mot de passe';

  @override
  String get loginResetBody =>
      'La réinitialisation du mot de passe en libre-service arrive bientôt. Pour accéder à votre compte, contactez l\'assistance Nkenten avec l\'e-mail ou le numéro de téléphone utilisé lors de l\'inscription.';

  @override
  String get commonGotIt => 'Compris';

  @override
  String get loginWelcomeBack => 'Bon retour';

  @override
  String get loginContactHint => 'ama@example.com ou 024 123 4567';

  @override
  String get loginEnterContact =>
      'Saisissez votre e-mail ou numéro de téléphone';

  @override
  String get loginEnterPassword => 'Saisissez votre mot de passe';

  @override
  String get loginForgotPassword => 'Mot de passe oublié ?';

  @override
  String get loginNewHere => 'Nouveau ? ';

  @override
  String get loginMechanicNote =>
      'Mécanicien ? Nkenten crée votre compte. Utilisez le lien envoyé par SMS.';

  @override
  String get commonBack => 'Retour';

  @override
  String get roleDriver => 'Conducteur';

  @override
  String get roleMechanic => 'Mécanicien';

  @override
  String get roleAdmin => 'Administrateur';
}
