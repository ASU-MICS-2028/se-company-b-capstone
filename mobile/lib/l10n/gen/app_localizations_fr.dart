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
      'Nous conservons les informations de votre compte, vos voitures, votre kilométrage et vos entretiens pour vous dire ce qui est à faire et pourquoi. Si vous ajoutez une photo de votre voiture, elle est gardée dans un espace de stockage privé géré pour nous par notre hébergeur, et vous seul pouvez la voir. Si Nkenten vous trouve un mécanicien, nous vous envoyons un SMS quand il accepte. Quand vous vous inscrivez ou réinitialisez votre mot de passe, nous pouvons envoyer un code à usage unique sur votre téléphone par SMS ou à votre e-mail. Quand vous envoyez une demande à un garage, nous prévenons le mécanicien par SMS et par e-mail, et quand il accepte ou refuse, nous vous prévenons par SMS, et par e-mail si votre compte en a un ; l\'e-mail passe par notre prestataire d\'e-mail. Votre position n\'est utilisée que pendant la recherche de mécaniciens à proximité et n\'est jamais conservée. Les messages, photos et enregistrements du moteur envoyés à l\'assistant AutoCare passent par un service d\'IA (Anthropic) pour obtenir une réponse ; nous ne les conservons pas, et votre nom et votre e-mail ne sont pas envoyés.';

  @override
  String get accountDeleteData => 'Demander la suppression de vos données';

  @override
  String get accountDeleteDataBody =>
      'Nous supprimerons votre compte, vos voitures, vos photos et votre historique d\'entretien. Cette action est irréversible.\n\nSaisissez votre mot de passe actuel pour confirmer.';

  @override
  String get accountLogOut => 'Se déconnecter';

  @override
  String get commonClose => 'Fermer';

  @override
  String get accountWhatWeStoreSummary =>
      'Les dossiers et photos de votre voiture. Position uniquement pendant la recherche.';

  @override
  String get accountDeletionTitle => 'Supprimer votre compte ?';

  @override
  String get accountDeletedBody =>
      'Votre compte, vos voitures et vos dossiers ont été supprimés. Vous êtes maintenant déconnecté.';

  @override
  String get accountDeleted => 'Compte supprimé';

  @override
  String get accountDeletionSubmitting => 'Envoi…';

  @override
  String get accountDeletionImmediate => 'Supprimer mes données';

  @override
  String get accountDeletionWrongPassword => 'Mot de passe incorrect';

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
      'Mécanicien ? Utilisez l\'application AutoCare Mechanic. Nkenten crée votre compte.';

  @override
  String get loginInviteLead => 'Première connexion ? ';

  @override
  String get loginMechanicCodeLink => 'Utilisez le code reçu par SMS.';

  @override
  String get inviteTitle => 'Configurez votre compte';

  @override
  String get inviteBody =>
      'Nkenten a créé votre fiche. Saisissez le code de connexion reçu par SMS, puis choisissez un mot de passe pour mettre à jour votre disponibilité.';

  @override
  String get inviteCodeLabel => 'Code de connexion';

  @override
  String get inviteCodeHelper => 'Dans le SMS envoyé par Nkenten';

  @override
  String get inviteCodeRequired => 'Saisissez le code reçu par SMS';

  @override
  String get inviteNewPassword => 'Nouveau mot de passe';

  @override
  String get inviteSubmit => 'Définir le mot de passe et continuer';

  @override
  String get inviteWrongCode =>
      'Ce code n\'est pas valide. Vérifiez le SMS de Nkenten et réessayez.';

  @override
  String get inviteExpired =>
      'Ce code a expiré ou a déjà été utilisé. Demandez-en un nouveau à Nkenten.';

  @override
  String get inviteAccountExists =>
      'Ce numéro a déjà un compte. Connectez-vous plutôt.';

  @override
  String get commonBack => 'Retour';

  @override
  String get roleDriver => 'Conducteur';

  @override
  String get roleMechanic => 'Mécanicien';

  @override
  String get roleAdmin => 'Administrateur';

  @override
  String get commonCancel => 'Annuler';

  @override
  String get commonRemove => 'Supprimer';

  @override
  String get commonYes => 'Oui';

  @override
  String get commonNotYet => 'Pas encore';

  @override
  String commonPercent(int value) {
    return '$value %';
  }

  @override
  String get findAMechanic => 'Trouver un mécanicien';

  @override
  String get logAService => 'Enregistrer un entretien';

  @override
  String vehicleRemoveTitle(String name) {
    return 'Supprimer $name ?';
  }

  @override
  String get vehicleRemoveBody =>
      'Cela retire la voiture, son historique de kilométrage et ses entretiens de votre garage.';

  @override
  String get vehicleLoadError =>
      'Impossible de charger les détails de la voiture';

  @override
  String get vehicleScheduleSupported => 'Calendrier pris en charge';

  @override
  String get vehicleCarDetails => 'Détails de la voiture';

  @override
  String get vehicleEditDetails => 'Modifier les détails';

  @override
  String get vehicleTabOverview => 'Aperçu';

  @override
  String get vehicleTabReminders => 'Rappels';

  @override
  String get vehicleTabHistory => 'Historique';

  @override
  String get vehicleRemindersLimited => 'Rappels limités';

  @override
  String get vehicleRemindersSupported => 'Rappels pris en charge';

  @override
  String get vehicleConfirmManualForCar =>
      'Vérifiez que vos informations correspondent au manuel du propriétaire pour activer les rappels de cette voiture.';

  @override
  String get vehicleNoVerifiedSchedule =>
      'Nous n\'avons pas encore de calendrier d\'entretien vérifié pour cette voiture, nous ne devinerons donc pas les intervalles. Consultez votre manuel du propriétaire ou demandez à un mécanicien.';

  @override
  String get vehicleConfirmManualButton =>
      'Confirmer le manuel du propriétaire';

  @override
  String get vehicleNoServicesYet =>
      'Aucun entretien enregistré pour l\'instant. Enregistrez votre dernier entretien pour que nous sachions ce qui est à faire.';

  @override
  String get vehicleMakeAndModel => 'Marque et modèle';

  @override
  String get vehicleModelYear => 'Année du modèle';

  @override
  String get vehicleEngine => 'Motorisation';

  @override
  String get vehicleBodyStyle => 'Carrosserie';

  @override
  String get vehicleFirstSoldIn => 'Premier pays de vente';

  @override
  String get vehicleDrivingConditions => 'Conditions de conduite';

  @override
  String get vehicleOdometer => 'Compteur';

  @override
  String get vehicleScheduleSource => 'Source du calendrier';

  @override
  String get vehicleManualEntry => 'Saisie manuelle (rappels limités)';

  @override
  String vehicleCatalogue(String id) {
    return 'Catalogue $id';
  }

  @override
  String get vehicleManualConfirmed => 'Manuel du propriétaire confirmé';

  @override
  String get vehicleRemoveCar => 'Supprimer la voiture';

  @override
  String get vehicleNickname => 'Surnom (facultatif)';

  @override
  String get vehicleNicknameHint => 'ex. Corolla familiale';

  @override
  String get vehicleManualCheckbox =>
      'J\'ai vérifié que ces informations correspondent à mon manuel du propriétaire';

  @override
  String get vehicleSaveChanges => 'Enregistrer les modifications';

  @override
  String get addWhichCar => 'De quelle voiture s\'agit-il ?';

  @override
  String get vehicleMake => 'Marque';

  @override
  String get vehicleModel => 'Modèle';

  @override
  String get addMakeHint => 'ex. Nissan';

  @override
  String get addModelHint => 'ex. Almera';

  @override
  String get addChooseMake => 'Choisir la marque';

  @override
  String get addChooseModel => 'Choisir le modèle';

  @override
  String get addChooseYear => 'Choisir l\'année';

  @override
  String get addChooseListed => 'Choisir parmi les voitures proposées';

  @override
  String get addNotListed => 'Ma voiture n\'est pas dans la liste';

  @override
  String get addWhereSold => 'Où a-t-elle été vendue neuve ?';

  @override
  String get addWhereSoldBody =>
      'Les calendriers en dépendent. Beaucoup de voitures au Ghana ont d\'abord été vendues aux États-Unis ou au Canada. L\'étiquette sur la portière du conducteur l\'indique souvent.';

  @override
  String get addEngineAndBody => 'Motorisation et carrosserie';

  @override
  String get addEngineBodyHelper =>
      'Pas sûr ? Choisissez « Je ne sais pas ». Nous afficherons « Calendrier inconnu » plutôt que de deviner.';

  @override
  String get addHowFar => 'Combien de kilomètres a-t-elle parcourus ?';

  @override
  String get addOdometerKm => 'Compteur (km)';

  @override
  String get addOdometerHelper =>
      'Le total affiché au tableau de bord, pas le compteur journalier';

  @override
  String get addWhereFind => 'Où le trouver ?';

  @override
  String get addPhotoTitle => 'Ajoutez une photo de votre voiture';

  @override
  String get addPhotoBody =>
      'Facultatif. Vous seul pouvez la voir. Évitez de photographier les plaques d\'immatriculation et les personnes. En attendant, nous affichons l\'illustration d\'une voiture similaire.';

  @override
  String get photoSheetBody =>
      'Vous seul pouvez la voir. Elle vous aide à distinguer vos voitures.';

  @override
  String get photoTake => 'Prendre une photo';

  @override
  String get photoChoose => 'Choisir dans vos photos';

  @override
  String get photoUploadFailed =>
      'Votre voiture est enregistrée, mais la photo n\'a pas été envoyée. Nous affichons une illustration pour l\'instant.';

  @override
  String vehiclePhotoOf(String vehicle) {
    return 'Photo de $vehicle';
  }

  @override
  String get addTakePhoto => 'Prendre ou choisir une photo';

  @override
  String get addSkipForNow => 'Passer pour l\'instant';

  @override
  String get addFindingOdometer => 'Trouver votre compteur';

  @override
  String get addOdometerHelpBody =>
      '1. Mettez le contact et regardez le combiné d\'instruments derrière le volant.\n\n2. Repérez la distance totale indiquée ODO (pas TRIP A ou TRIP B, qui se remettent à zéro).\n\n3. Si votre voiture importée des États-Unis affiche des miles (mi), multipliez par 1,61 pour obtenir des kilomètres (par exemple, 30 000 mi ≈ 48 300 km).';

  @override
  String get addACar => 'Ajouter une voiture';

  @override
  String addStepOf(int step) {
    return 'Étape $step sur 4';
  }

  @override
  String get addStandBack =>
      'Reculez pour que toute la voiture tienne dans le cadre';

  @override
  String get addIllustration => 'Illustration d\'une voiture similaire';

  @override
  String addCarAdded(String name) {
    return '$name ajoutée';
  }

  @override
  String addFollowingGuide(String make) {
    return 'Suit le guide $make pour cette voiture.';
  }

  @override
  String get addConfirmManual =>
      'Vérifiez que vos informations correspondent au manuel du propriétaire pour activer les rappels.';

  @override
  String get addNoVerifiedSchedule =>
      'Pas de calendrier vérifié, les rappels sont donc limités.';

  @override
  String get addWhichGuide => 'Quel guide ?';

  @override
  String get addWhatStillWorks => 'Qu\'est-ce qui fonctionne quand même ?';

  @override
  String addWhichGuideBody(String make, String model, String catalogue) {
    return 'Nous utilisons le calendrier d\'entretien officiel $make $model (catalogue $catalogue) et indiquons la source exacte sur chaque rappel.';
  }

  @override
  String get addCatalogueVerified => 'vérifié';

  @override
  String get addConfirmLaterBody =>
      'Ouvrez Détails de la voiture → Modifier à tout moment pour confirmer votre manuel du propriétaire et activer les rappels. En attendant, vous pouvez toujours enregistrer des entretiens et trouver des mécaniciens évalués par Nkenten.';

  @override
  String get addStillWorksBody =>
      'Vous pouvez toujours enregistrer chaque entretien, garder l\'historique du compteur au même endroit et trouver des mécaniciens évalués par Nkenten.';

  @override
  String get addOneMoreThing => 'Encore une chose';

  @override
  String get addLogLastServiceBody =>
      'Enregistrez votre dernier entretien pour que nous sachions ce qui est à faire.';

  @override
  String get addLogLastService => 'Enregistrer votre dernier entretien';

  @override
  String get addGoToGarage => 'Aller au garage';

  @override
  String get garageYourGarage => 'Votre garage';

  @override
  String get garageAddAnother => 'Ajouter une autre voiture';

  @override
  String garageHi(String name) {
    return 'Bonjour $name';
  }

  @override
  String get garageAddFirst => 'Ajoutez votre première voiture';

  @override
  String get garageAddFirstBody =>
      'Recevez des rappels qui expliquent pourquoi un entretien est dû.';

  @override
  String garageOverdueCount(int count) {
    return '$count en retard';
  }

  @override
  String garageApproachingCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count bientôt dus',
      one: '$count bientôt dû',
    );
    return '$_temp0';
  }

  @override
  String get commonOr => ' ou ';

  @override
  String get commonSavedOffline =>
      'Enregistré sur votre téléphone. La synchronisation se fera dès votre retour en ligne.';

  @override
  String reminderSnoozedUntil(String date) {
    return 'Reporté jusqu\'au $date.';
  }

  @override
  String reminderDueNowParts(String parts) {
    return 'À faire maintenant ($parts).';
  }

  @override
  String get reminderDueNow => 'À faire maintenant.';

  @override
  String reminderDueBy(String parts) {
    return 'À faire avant $parts.';
  }

  @override
  String reminderSnoozedBanner(String date) {
    return 'Reporté jusqu\'au $date. Revient plus tôt en cas de retard.';
  }

  @override
  String reminderSource(String title) {
    return 'Source : $title';
  }

  @override
  String reminderEveryKm(String km) {
    return 'tous les $km km';
  }

  @override
  String reminderEveryMonths(int months) {
    String _temp0 = intl.Intl.pluralLogic(
      months,
      locale: localeName,
      other: 'tous les $months mois',
      one: 'chaque mois',
    );
    return '$_temp0';
  }

  @override
  String reminderSchedule(String parts) {
    return 'Calendrier : $parts.';
  }

  @override
  String reminderLastServiceAt(String date, String km) {
    return 'Dernier entretien : $date à $km km.';
  }

  @override
  String reminderLastService(String date) {
    return 'Dernier entretien : $date.';
  }

  @override
  String get reminderWhyDue => 'Pourquoi est-ce dû ?';

  @override
  String get reminderCalculatedFrom =>
      'Calculé à partir de votre calendrier d\'entretien vérifié et de l\'historique de vos entretiens.';

  @override
  String get reminderMarkDone => 'Marquer comme fait';

  @override
  String get reminderChangeSnooze => 'Modifier le report';

  @override
  String get reminderSnooze => 'Reporter';

  @override
  String get reminderCannotSnoozeHelp =>
      'Les rappels en retard ne peuvent pas être reportés. Trouvez un mécanicien, ou marquez-le comme fait s\'il a été fait.';

  @override
  String get remindersOdometerSaved =>
      'Compteur enregistré. Rappels mis à jour.';

  @override
  String remindersCodeReported(String code) {
    return 'Code du tableau de bord $code signalé.';
  }

  @override
  String get remindersLoadError => 'Impossible de charger les rappels.';

  @override
  String get remindersOdometerStale =>
      'Votre relevé de compteur date de plus de 30 jours.';

  @override
  String get remindersUpdateOdometer => 'Mettre à jour le compteur';

  @override
  String remindersThingsNeedDoing(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count choses à faire',
      one: '$count chose à faire',
    );
    return '$_temp0';
  }

  @override
  String get remindersAllUpToDate => 'Tout est à jour';

  @override
  String get remindersComingUp => 'À venir';

  @override
  String get remindersNoVerifiedSchedule =>
      'Pas de calendrier vérifié pour cette voiture.';

  @override
  String get remindersWhatCanIDo => 'Que puis-je faire ?';

  @override
  String get remindersConfirmToUnlock =>
      'Consultez votre manuel du propriétaire et confirmez les informations de votre voiture pour débloquer des rappels vérifiés. Vous pouvez toujours enregistrer des entretiens et trouver des mécaniciens évalués par Nkenten.';

  @override
  String get remindersNoGuessing =>
      'Nous ne devinons pas les intervalles sans calendrier vérifié pour votre voiture. Consultez votre manuel du propriétaire, continuez à enregistrer vos entretiens ici ou demandez à un mécanicien évalué par Nkenten.';

  @override
  String remindersRowSnoozed(String state, String date) {
    return '$state · reporté jusqu\'au $date';
  }

  @override
  String remindersRowUpdateOdometer(String state) {
    return '$state · mettre à jour le compteur';
  }

  @override
  String remindersRowDueBy(String state, String date) {
    return '$state · à faire avant le $date';
  }

  @override
  String remindersRowDueAt(String state, String km) {
    return '$state · à faire à $km km';
  }

  @override
  String remindersUpToDateHeading(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count autres sont à jour',
      one: '$count est à jour',
    );
    return '$_temp0';
  }

  @override
  String get remindersDashboardFirst =>
      'Votre tableau de bord passe en premier';

  @override
  String get remindersDashboardSooner =>
      'Votre tableau de bord peut demander un entretien plus tôt.';

  @override
  String remindersCode(String code) {
    return 'Code $code';
  }

  @override
  String get remindersReportCode => 'Signaler un code du tableau de bord';

  @override
  String get snoozeOneWeek => 'Pendant 1 semaine';

  @override
  String get snoozeTwoWeeks => 'Pendant 2 semaines';

  @override
  String get snoozeOneMonth => 'Pendant 1 mois';

  @override
  String get snoozeTitle => 'Reporter ce rappel';

  @override
  String get snoozeBody =>
      'Il revient à la date choisie. S\'il passe en retard avant, il revient immédiatement.';

  @override
  String snoozeUntil(String date) {
    return 'Jusqu\'au $date';
  }

  @override
  String get odometerEnterCurrent =>
      'Saisissez le kilométrage actuel du compteur.';

  @override
  String get odometerWhereToFind => 'Où trouver votre compteur';

  @override
  String get odometerWhereToFindBody =>
      'Regardez le total de kilomètres au tableau de bord derrière le volant — généralement indiqué ODO (pas Trip A ou Trip B). Saisissez le nombre entier sans décimales.';

  @override
  String odometerLastReading(String km) {
    return 'Dernier relevé : $km km';
  }

  @override
  String odometerLastReadingOn(String km, String date) {
    return 'Dernier relevé : $km km le $date';
  }

  @override
  String get odometerEnterTotal =>
      'Saisissez le total de kilomètres affiché au tableau de bord.';

  @override
  String get odometerReadingToday => 'Relevé du jour (km)';

  @override
  String get odometerMuchHigher =>
      'Ce kilométrage est bien plus élevé que votre relevé précédent. Est-ce correct ?';

  @override
  String get odometerLower =>
      'Ce kilométrage est inférieur à votre relevé précédent. Est-ce correct ?';

  @override
  String odometerYesRight(String km) {
    return 'Oui, $km km est correct';
  }

  @override
  String get odometerSaveReading => 'Enregistrer le relevé';

  @override
  String get minderReportCode => 'Signaler le code';

  @override
  String minderReportCodeValue(String code) {
    return 'Signaler le code $code';
  }

  @override
  String get minderEnterCode =>
      'Saisissez le code affiché au tableau de bord de votre voiture.';

  @override
  String get minderWhichCode => 'Quel code s\'affiche au tableau de bord ?';

  @override
  String get minderWhichCodeBody =>
      'Choisissez le code affiché avec le symbole de clé. Le rappel correspondant devient à faire maintenant.';

  @override
  String get minderCode7Hint => 'Remplacer le liquide de frein';

  @override
  String get minderCodeAHint => 'Remplacer l\'huile moteur';

  @override
  String get minderCode2Hint =>
      'Remplacer les filtres à air du moteur et de l\'habitacle';

  @override
  String get minderAnotherCode => 'Un autre code';

  @override
  String get minderAnotherCodeHint =>
      'Nous le noterons. Consultez votre manuel pour sa signification.';

  @override
  String get minderDashboardCode => 'Code du tableau de bord';

  @override
  String get minderCodeHint => 'ex. 0 ou B1';

  @override
  String commonYesIsRight(String value) {
    return 'Oui, $value est correct';
  }

  @override
  String get commonNext => 'Suivant';

  @override
  String get commonNo => 'Non';

  @override
  String get commonNotSure => 'Pas sûr';

  @override
  String get logDateOfService => 'Date de l\'entretien';

  @override
  String get logSavedOil => 'Entretien enregistré. L\'huile moteur est à jour.';

  @override
  String logSavedOne(String service) {
    return 'Entretien enregistré : $service.';
  }

  @override
  String get logSaved => 'Entretien enregistré.';

  @override
  String get logWhatWasDone => 'Qu\'est-ce qui a été fait ?';

  @override
  String get logPickEverything =>
      'Sélectionnez tout ce qui figure sur la facture.';

  @override
  String get logFewerServices => 'Moins d\'entretiens';

  @override
  String get logMoreServices => 'Plus d\'entretiens';

  @override
  String get logWhenDone => 'Quand a-t-il été fait ?';

  @override
  String get logDateOnReceipt => 'La date figurant sur la facture';

  @override
  String get logMuchHigher => 'Bien plus élevé que votre dernier relevé';

  @override
  String get logLower => 'Inférieur à votre dernier relevé';

  @override
  String logOptionalLastReading(String km) {
    return 'Facultatif. Dernier relevé : $km km';
  }

  @override
  String logOptionalLastReadingOn(String km, String date) {
    return 'Facultatif. Dernier relevé : $km km le $date';
  }

  @override
  String get logOptionalEnterKm =>
      'Facultatif. Saisissez le nombre entier de kilomètres affiché au tableau de bord.';

  @override
  String get logWhatOdometerSaid => 'Qu\'indiquait le compteur ?';

  @override
  String get logOdometerAtService => 'Compteur lors de l\'entretien (km)';

  @override
  String get logChangeReading => 'Modifier le relevé';

  @override
  String get logSkipDontKnow => 'Passer, je ne sais pas';

  @override
  String get logOneLastQuestion => 'Une dernière question';

  @override
  String get logCheckAndSave => 'Vérifier et enregistrer';

  @override
  String get logOilGradeQuestion =>
      'L\'huile était-elle de la qualité indiquée dans votre manuel du propriétaire ?';

  @override
  String get logReviewDetails =>
      'Vérifiez les détails de l\'entretien avant d\'enregistrer.';

  @override
  String get logOilYesHint => 'Les rappels utilisent l\'intervalle normal';

  @override
  String get logOilNoHint =>
      'Nous n\'utiliserons pas l\'intervalle de vidange normal. Consultez votre manuel pour savoir quand la refaire.';

  @override
  String get logOilNotSureHint =>
      'Nous n\'utiliserons pas l\'intervalle de vidange normal. Nous vous demanderons de consulter votre manuel.';

  @override
  String get logYoureSaving => 'VOUS ENREGISTREZ';

  @override
  String get logNotes => 'Notes (facultatif)';

  @override
  String get logNotesHint => 'ex. Nom du garage ou pièces utilisées';

  @override
  String get logSaveService => 'Enregistrer l\'entretien';

  @override
  String get logYourLastReading => 'votre dernier relevé';

  @override
  String logIsMuchHigher(String entered, String latest) {
    return '$entered, c\'est bien plus que $latest';
  }

  @override
  String logIsLower(String entered, String latest) {
    return '$entered, c\'est moins que $latest';
  }

  @override
  String logLastReadingShort(String km) {
    return 'Dernier relevé : $km.';
  }

  @override
  String logLastReadingShortOn(String km, String date) {
    return 'Dernier relevé : $km le $date.';
  }

  @override
  String get logDoubleCheck => 'Vérifiez ce relevé avant d\'enregistrer.';

  @override
  String get logService => 'Entretien';

  @override
  String get logOilUpToDateRefreshed =>
      'L\'huile moteur est à jour. Vos rappels ont été actualisés.';

  @override
  String get logHistoryUpdated =>
      'Votre historique d\'entretien et vos rappels ont été mis à jour.';

  @override
  String get logServiceLogged => 'Entretien enregistré';

  @override
  String get historyChangeOdometer => 'Modifier le relevé du compteur';

  @override
  String historyEnterRightReading(String service) {
    return 'Saisissez le bon relevé du compteur (km) pour $service.';
  }

  @override
  String get historySaveAndSync => 'Enregistrer et synchroniser';

  @override
  String get historyLoadError =>
      'Impossible de charger l\'historique d\'entretien.';

  @override
  String get historyEmptyTitle => 'Aucun entretien enregistré';

  @override
  String get historyEmptyBody =>
      'Vos vidanges, permutations de pneus et contrôles passés s\'afficheront ici, du plus récent au plus ancien.';

  @override
  String get historySyncing => 'Synchronisation des entretiens enregistrés…';

  @override
  String get historyHeading => 'HISTORIQUE D\'ENTRETIEN';

  @override
  String get historyWaitingToSync => 'En attente de synchronisation';

  @override
  String get historyThisReading => 'ce relevé';

  @override
  String historyNeedsAttention(String service) {
    return 'À vérifier · $service';
  }

  @override
  String get historyNeedsConfirmation =>
      'Ce relevé enregistré doit être confirmé avant la synchronisation.';

  @override
  String get historyChangeReading => 'Modifier le relevé';

  @override
  String get historyDiscard => 'Supprimer';

  @override
  String mechDistance(String place, String km) {
    return '$place · environ $km km';
  }

  @override
  String get mechJustNow => 'à l\'instant';

  @override
  String mechMinutesAgo(int minutes) {
    return 'il y a $minutes min';
  }

  @override
  String mechHoursAgo(int hours) {
    return 'il y a $hours h';
  }

  @override
  String mechDaysAgo(int days) {
    return 'il y a $days jours';
  }

  @override
  String get mechAvailable => 'Disponible';

  @override
  String get mechBusy => 'Occupé';

  @override
  String get mechUnavailable => 'Indisponible';

  @override
  String get mechAvailabilityUnknown => 'Disponibilité inconnue';

  @override
  String mechUnknownLastReport(String ago) {
    return 'Disponibilité inconnue · dernier signalement $ago';
  }

  @override
  String mechReported(String status, String ago) {
    return '$status · signalé $ago';
  }

  @override
  String mechNotChecked(int count, String service) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count non vérifiés pour $service',
      one: '$count non vérifié pour $service',
    );
    return '$_temp0';
  }

  @override
  String mechServiceArea(String place, String km) {
    return '$place · intervient dans un rayon de $km km';
  }

  @override
  String mechProfileAgo(String status, String ago) {
    return '$status · $ago (pas une heure d\'arrivée)';
  }

  @override
  String get mechUnknownCallFirst =>
      'Disponibilité inconnue. Appelez avant de vous déplacer.';

  @override
  String mechAssessedBy(String date) {
    return 'Évalué le $date par un évaluateur Nkenten.';
  }

  @override
  String mechMoreSkills(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count autres compétences, non vérifiées',
      one: '$count autre compétence, non vérifiée',
    );
    return '$_temp0';
  }

  @override
  String get errorLocationOff =>
      'La localisation est désactivée sur votre téléphone. Saisissez plutôt votre quartier.';

  @override
  String get errorLocationDenied =>
      'Nkenten ne peut pas utiliser votre position. Saisissez plutôt votre quartier.';

  @override
  String get errorLocationBlocked =>
      'La localisation est bloquée pour Nkenten dans les réglages de votre téléphone. Saisissez plutôt votre quartier.';

  @override
  String get errorLocationNotFound =>
      'Nous n\'avons pas pu trouver votre position. Saisissez plutôt votre quartier.';

  @override
  String get commonHide => 'Masquer';

  @override
  String get commonShow => 'Afficher';

  @override
  String get commonOk => 'OK';

  @override
  String get commonNotNow => 'Pas maintenant';

  @override
  String get pushOpen => 'Ouvrir';

  @override
  String get mechYou => 'vous';

  @override
  String mechNearWithin(String origin, String km) {
    return 'Près de $origin · dans un rayon de $km km';
  }

  @override
  String get mechSearching => 'Recherche…';

  @override
  String mechUnknownNeighbourhood(String place) {
    return 'Nous ne couvrons pas encore $place. Vouliez-vous dire l\'un de ces quartiers ?';
  }

  @override
  String get mechBestMatch => 'MEILLEUR CHOIX';

  @override
  String get mechOtherOptions => 'AUTRES OPTIONS';

  @override
  String get mechNoAssessedHere => 'Pas encore de mécanicien évalué ici';

  @override
  String get mechAllUnavailableTitle =>
      'Les mécaniciens à proximité sont actuellement indisponibles';

  @override
  String get mechChangeSearch => 'Changer de service ou de zone';

  @override
  String mechNoneWithin(String km, String origin) {
    return 'Aucun mécanicien vérifié à moins de $km km de $origin.';
  }

  @override
  String mechSearchWithinKm(String km) {
    return 'Chercher dans un rayon de $km km';
  }

  @override
  String get mechAllUnavailableBody =>
      'Les mécaniciens vérifiés à proximité se sont déclarés indisponibles.';

  @override
  String get mechIncludeUnavailable => 'Inclure les indisponibles';

  @override
  String get mechWidest => '40 km est le rayon de recherche maximal.';

  @override
  String mechNotCheckedForHeading(String service) {
    return 'NON VÉRIFIÉS POUR $service';
  }

  @override
  String get mechSkillsNotChecked =>
      'Nkenten n\'a pas vérifié ces compétences.';

  @override
  String get mechLoading => 'Chargement du mécanicien…';

  @override
  String get mechBackToResults => 'Retour aux résultats';

  @override
  String get mechCheckedByNkentenHeading => 'VÉRIFIÉ PAR NKENTEN';

  @override
  String get mechSkillsNotCheckedYet =>
      'Nkenten n\'a pas encore vérifié les compétences de ce mécanicien.';

  @override
  String get mechChecked => 'Vérifié';

  @override
  String get mechNotCheckedYet => 'Pas encore vérifié par Nkenten';

  @override
  String get mechListingUnavailable => 'Cette fiche n\'est pas disponible';

  @override
  String get mechUnderReview =>
      'Elle est peut-être en cours de vérification. Choisissez un autre mécanicien.';

  @override
  String get mechMechanic => 'Mécanicien';

  @override
  String get mechLoadingServices => 'Chargement des services…';

  @override
  String get mechServicesLoadError => 'Impossible de charger les services.';

  @override
  String get mechWeList =>
      'Nous listons les mécaniciens dont Nkenten a vérifié les compétences en personne.';

  @override
  String get mechSearchWithin => 'Chercher dans un rayon de';

  @override
  String get mechSearch => 'Rechercher';

  @override
  String get mechFindingLocation => 'Recherche de votre position…';

  @override
  String get mechUseMyLocationInstead => 'Utiliser plutôt ma position';

  @override
  String get mechNotCheckedByNkenten => 'Non vérifié par Nkenten';

  @override
  String get mechDemoContact =>
      'Garage de démonstration, inventé pour les tests. Dans l\'application réelle, ce bouton ouvre votre téléphone pour appeler. Un appel sert seulement à poser des questions. Il ne réserve pas de service.';

  @override
  String get mechRequestService => 'Demander le service';

  @override
  String get mechCallGarage => 'Appeler le garage';

  @override
  String mechCallName(String name) {
    return 'Appeler $name';
  }

  @override
  String mechRequestTitle(String service) {
    return 'Demander : $service ?';
  }

  @override
  String mechRequestBody(String name) {
    return '$name reçoit votre demande et l\'accepte ou la refuse. Vous pouvez la suivre dans Mes demandes.';
  }

  @override
  String get mechSendRequest => 'Envoyer la demande';

  @override
  String get mechRequestSent => 'Demande envoyée';

  @override
  String mechRequestSentBody(String name) {
    return '$name va accepter ou refuser. Vous verrez la réponse dans Mes demandes.';
  }

  @override
  String get mechBackToMechanics => 'Retour à Mécaniciens';

  @override
  String get mechRequestPending =>
      'Vous avez déjà envoyé une demande à ce garage. Vous verrez sa réponse dans Mes demandes.';

  @override
  String get mechRequestPaused =>
      'Ce garage ne prend pas de demandes pour le moment. Choisissez un autre mécanicien.';

  @override
  String get mechRequestDailyLimit =>
      'Vous avez envoyé 3 demandes aujourd\'hui. Réessayez demain.';

  @override
  String get mechNoContactDetails =>
      'Les coordonnées de ce garage ne sont pas encore dans l\'application.';

  @override
  String get mechLocationTitle =>
      'Utiliser votre position pour cette recherche ?';

  @override
  String get mechLocationBody =>
      'Utilisée une seule fois pour cette recherche. Jamais enregistrée ni partagée.';

  @override
  String get mechUseMyLocation => 'Utiliser ma position';

  @override
  String get mechNeighbourhood => 'Quartier';

  @override
  String get mechNeighbourhoodHint => 'ex. Osu';

  @override
  String get mechWhatDoYouNeed => 'De quoi avez-vous besoin ?';

  @override
  String mechWhatDoYouNeedValue(String value) {
    return 'De quoi avez-vous besoin ? $value';
  }

  @override
  String get mechNotSearchableYet => 'Pas encore disponible à la recherche';

  @override
  String get mechChooseService => 'Choisir un service';

  @override
  String get commonOdometerHint => 'ex. 53 400';

  @override
  String get addYearHint => 'ex. 2016';

  @override
  String get mlOverline => 'MA FICHE';

  @override
  String get mlRightNow => 'En ce moment, je suis…';

  @override
  String get mlAvailableHint => 'Je peux prendre un travail aujourd\'hui';

  @override
  String get mlBusyHint => 'Je prends des réservations pour plus tard';

  @override
  String get mlUnavailableHint => 'Masqué dans la recherche';

  @override
  String get mlUpdate => 'Mettre à jour ma disponibilité';

  @override
  String mlLastUpdated(String when) {
    return 'Dernière mise à jour : $when. Après 24 heures, les conducteurs voient « Disponibilité inconnue ».';
  }

  @override
  String get mlLastUpdatedJustNow => 'Mis à jour à l\'instant.';

  @override
  String get mlNeverReported =>
      'Vous n\'avez pas encore indiqué votre disponibilité : les conducteurs voient « Disponibilité inconnue ».';

  @override
  String mlSaved(String status) {
    return 'Enregistré. Les conducteurs voient maintenant « $status · signalé à l\'instant ».';
  }

  @override
  String get mlPaused =>
      'En pause pendant que Nkenten examine une réclamation. Les conducteurs ne peuvent pas vous trouver pour le moment.';

  @override
  String mlPausedReason(String reason) {
    return 'Motif : $reason';
  }

  @override
  String get mlPausedFooter =>
      'Nkenten vous contactera pour entendre votre version.';

  @override
  String get mlPhoneShared =>
      'Les conducteurs que vous acceptez verront le numéro de téléphone de ce compte.';

  @override
  String get mlNoListing =>
      'Aucune fiche n\'est encore liée à ce compte. Veuillez contacter Nkenten.';

  @override
  String get errorListingPaused =>
      'Votre fiche est en pause : vous ne pouvez pas changer votre disponibilité.';

  @override
  String get mlNotPublished =>
      'Les conducteurs ne vous trouvent pas encore. Votre fiche apparaîtra dans la recherche dès que Nkenten aura vérifié l\'un de vos services.';

  @override
  String get accountIllustrationCredit =>
      'Illustrations de Storyset (storyset.com)';

  @override
  String get assistantFabLabel => 'Demander à l\'assistant AutoCare';

  @override
  String get assistantTitle => 'Assistant AutoCare';

  @override
  String get assistantGreeting =>
      'Bonjour ! Je suis votre assistant AutoCare. Dites-moi ce qui ne va pas avec votre voiture, enregistrez le bruit du moteur ou prenez en photo un voyant ou une pièce, et je vous aiderai à comprendre.';

  @override
  String get assistantSuggestNoise => 'Bruit moteur étrange';

  @override
  String get assistantSuggestWarningLight => 'Voyant allumé';

  @override
  String get assistantSuggestNoStart => 'La voiture ne démarre pas';

  @override
  String get assistantInputHint => 'Décrivez le problème';

  @override
  String get assistantSend => 'Envoyer';

  @override
  String get assistantRecord => 'Enregistrer le bruit du moteur';

  @override
  String get assistantStopRecording => 'Arrêter l\'enregistrement';

  @override
  String assistantRecording(String elapsed, String max) {
    return 'Enregistrement $elapsed / $max';
  }

  @override
  String get assistantAddPhoto => 'Ajouter une photo';

  @override
  String get assistantTakePhoto => 'Prendre une photo';

  @override
  String get assistantChoosePhoto => 'Choisir dans la galerie';

  @override
  String assistantEngineSound(String duration) {
    return 'Bruit du moteur · $duration';
  }

  @override
  String get assistantPhoto => 'Photo';

  @override
  String get assistantRemoveAttachment => 'Retirer';

  @override
  String get assistantTyping => 'AutoCare réfléchit…';

  @override
  String get assistantSoundMatch => 'Son reconnu';

  @override
  String get assistantOffline =>
      'Vous êtes hors ligne. Vérifiez votre connexion, puis touchez Réessayer.';

  @override
  String get assistantTooLarge =>
      'Ce fichier est trop lourd. Essayez un enregistrement plus court ou une autre photo.';

  @override
  String get assistantUnavailable =>
      'L\'assistant n\'est pas disponible pour le moment. Réessayez dans quelques minutes.';

  @override
  String get assistantAttachmentMissing =>
      'L\'enregistrement ou la photo n\'est plus sur le téléphone. Ajoutez-le à nouveau.';

  @override
  String get assistantMicDenied =>
      'Autorisez l\'accès au micro pour AutoCare dans les Réglages pour enregistrer le bruit du moteur.';

  @override
  String get assistantPhotoFailed =>
      'Impossible d\'ouvrir l\'appareil photo ou les photos. Vérifiez les autorisations d\'AutoCare dans les Réglages.';

  @override
  String get assistantSubtitle =>
      'De l\'aide pour votre voiture, à tout moment';

  @override
  String get assistantWelcomeTitle => 'Que se passe-t-il avec votre voiture ?';

  @override
  String get assistantUrgencyStop => 'Arrêtez de rouler maintenant';

  @override
  String get assistantUrgencySoon => 'Voyez un mécanicien bientôt';

  @override
  String get assistantNotInspection =>
      'Ceci ne remplace pas l\'inspection d\'un mécanicien.';

  @override
  String get assistantDailyLimit =>
      'Vous avez atteint la limite de 30 messages par jour avec l\'assistant. Réessayez demain.';

  @override
  String get assistantMediaNoticeTitle =>
      'Les photos et enregistrements sont envoyés à un service d\'IA';

  @override
  String get assistantMediaNoticeBody =>
      'Pour répondre, AutoCare envoie votre photo ou l\'enregistrement du moteur, avec votre message, à un service d\'IA (Anthropic). Nous ne les conservons pas sur nos serveurs, et votre nom et votre e-mail ne sont pas envoyés.';

  @override
  String get assistantFindMechanic => 'Trouver un mécanicien';

  @override
  String get assistantRecordingHint => 'Tenez le téléphone près du moteur';

  @override
  String get assistantQuickReplies => 'Réponses rapides';

  @override
  String get assistantHistory => 'Conversations passées';

  @override
  String get assistantHistoryEmpty =>
      'Vos conversations sont gardées ici, sur ce téléphone uniquement.';

  @override
  String get assistantEndChat => 'Terminer la conversation';

  @override
  String get assistantChatEnded =>
      'Conversation terminée. Retrouvez-la dans Conversations passées.';

  @override
  String get assistantOpenNow => 'En cours';

  @override
  String get assistantDeleteChat => 'Supprimer la conversation';

  @override
  String get assistantUseMyLocation => 'Utiliser ma position';

  @override
  String get assistantTypeNeighbourhood =>
      'Ou tapez votre quartier, par exemple Osu.';

  @override
  String get assistantLocationShared => 'Position partagée pour ce message';

  @override
  String get assistantMechanicsFound => 'Mécaniciens trouvés';

  @override
  String assistantCheckedFor(String service) {
    return 'Vérifié pour $service';
  }

  @override
  String get mrNavRequests => 'Demandes';

  @override
  String get mrNavListing => 'Ma fiche';

  @override
  String mrNavRequestsBadge(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count nouvelles',
      one: '$count nouvelle',
    );
    return 'Demandes, $_temp0';
  }

  @override
  String mrNewRequestBanner(String title, String area) {
    return 'Nouvelle demande : $title près de $area';
  }

  @override
  String get mrNewRequestView => 'Voir';

  @override
  String get mrTitle => 'Demandes';

  @override
  String get mrSubtitle => 'Des travaux de conducteurs près de chez vous';

  @override
  String mrNewCount(int count) {
    return 'NOUVELLES · $count';
  }

  @override
  String get mrAcceptedHeader => 'ACCEPTÉES';

  @override
  String mrAway(String place, String km) {
    return '$place · à $km km';
  }

  @override
  String mrAssigned(String place, String km) {
    return 'Attribuée par Nkenten · $place · $km km';
  }

  @override
  String mrAssignedNoDistance(String place) {
    return 'Attribuée par Nkenten · $place';
  }

  @override
  String get mrAgeNow => 'Maintenant';

  @override
  String mrAgeMinutes(int minutes) {
    return '$minutes min';
  }

  @override
  String mrAgeHours(int hours) {
    return '$hours h';
  }

  @override
  String mrAgeDays(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days jours',
      one: '1 jour',
    );
    return '$_temp0';
  }

  @override
  String get mrDetails => 'Détails';

  @override
  String get mrHideDetails => 'Masquer les détails';

  @override
  String mrCar(String car) {
    return 'Voiture : $car';
  }

  @override
  String mrNote(String note) {
    return 'Note : « $note »';
  }

  @override
  String get mrNumberAfterAccept =>
      'Son numéro vous est communiqué dès que vous acceptez.';

  @override
  String mrDriver(String name, String phone) {
    return 'Conducteur : $name · $phone';
  }

  @override
  String mrDriverNoPhone(String name) {
    return 'Conducteur : $name';
  }

  @override
  String get mrDecline => 'Refuser';

  @override
  String get mrAccept => 'Accepter';

  @override
  String get mrCallDriver => 'Appeler le conducteur';

  @override
  String mrAcceptedNotice(String name) {
    return 'Acceptée. Appelez $name pour confirmer.';
  }

  @override
  String get mrAcceptedNoticeNoName =>
      'Acceptée. Appelez le conducteur pour confirmer.';

  @override
  String get mrDeclinedNotice => 'Demande refusée.';

  @override
  String get mrClosedNotice =>
      'Cette demande a déjà reçu une réponse. La liste est maintenant à jour.';

  @override
  String get mrPausedNotice =>
      'Votre fiche est suspendue : vous ne pouvez pas accepter de demandes pour le moment.';

  @override
  String get mrDeclineTitle => 'Refuser cette demande ?';

  @override
  String get mrDeclineHint =>
      'Facultatif : dites-nous pourquoi. Le conducteur n\'en est pas informé.';

  @override
  String get mrReasonTooFar => 'Trop loin';

  @override
  String get mrReasonBusy => 'Occupé en ce moment';

  @override
  String get mrReasonNotMyJob => 'Je ne fais pas ce type de travail';

  @override
  String get mrDeclineJob => 'Refuser la demande';

  @override
  String get mrEmptyTitle => 'Aucune demande pour le moment';

  @override
  String get mrEmptyBody =>
      'Tenez votre disponibilité à jour pour que les conducteurs vous trouvent.';

  @override
  String get mrNoDriverPhone =>
      'Ce conducteur n\'a pas ajouté de numéro de téléphone : il n\'y a pas de numéro à appeler.';

  @override
  String get mrDemoCall =>
      'Demande de démonstration, inventée pour les tests. Dans l\'application réelle, vous appelleriez le conducteur d\'ici. Aucun appel n\'est passé.';

  @override
  String mrCallFailed(String phone) {
    return 'Impossible d\'ouvrir l\'application Téléphone. Le numéro est le $phone.';
  }

  @override
  String get appTitleMechanic => 'Nkenten AutoCare Mechanic';

  @override
  String get wrongAppMechanicTitle =>
      'Cette application est pour les conducteurs';

  @override
  String get wrongAppMechanicBody =>
      'Vous êtes connecté en tant que mécanicien. Vos demandes et votre fiche sont dans l\'application AutoCare Mechanic.';

  @override
  String get wrongAppDriverTitle =>
      'Cette application est pour les mécaniciens';

  @override
  String get wrongAppDriverBody =>
      'Vous êtes connecté en tant que conducteur. Vos voitures et vos rappels sont dans l\'application AutoCare.';

  @override
  String get myRequestsTitle => 'Mes demandes';

  @override
  String get myRequestsView => 'Voir mes demandes';

  @override
  String get myRequestsAccountSubtitle => 'Voir quels garages ont répondu';

  @override
  String get myRequestsEmptyTitle => 'Aucune demande pour l\'instant';

  @override
  String get myRequestsEmptyBody =>
      'Trouvez un mécanicien et touchez Demander le service. Sa réponse s\'affiche ici.';

  @override
  String get myRequestsFind => 'Trouver un mécanicien';

  @override
  String myRequestsSent(String service, String date) {
    return '$service · envoyée le $date';
  }

  @override
  String myRequestsPendingBody(String name) {
    return 'En attente de la réponse de $name.';
  }

  @override
  String myRequestsAcceptedBody(String name) {
    return '$name a accepté et va vous appeler.';
  }

  @override
  String get myRequestsDeclinedBody =>
      'Ce garage ne peut pas la prendre. Essayez un autre mécanicien.';

  @override
  String get myRequestsCancel => 'Annuler la demande';

  @override
  String get myRequestsCancelTitle => 'Annuler cette demande ?';

  @override
  String myRequestsCancelBody(String name) {
    return '$name ne la verra plus. Vous pourrez redemander plus tard.';
  }

  @override
  String get myRequestsKeep => 'La garder';

  @override
  String get myRequestsCancelled => 'Demande annulée';

  @override
  String get requestStatusPending => 'En attente de réponse';

  @override
  String get requestStatusAccepted => 'Acceptée';

  @override
  String get requestStatusDeclined => 'Refusée';

  @override
  String get requestStatusCancelled => 'Annulée';

  @override
  String get errorRequestClosed => 'Cette demande a déjà une réponse.';

  @override
  String get mrCancelledNotice =>
      'Le conducteur a annulé cette demande. La liste est maintenant à jour.';

  @override
  String garageRequestsMore(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '+$count autres en attente',
      one: '+1 autre en attente',
    );
    return '$_temp0';
  }

  @override
  String get garageRequestSection => 'VOTRE DEMANDE DE SERVICE';

  @override
  String get authCodeLabel => 'Code';

  @override
  String get authCodeEnterSix => 'Saisissez le code à 6 chiffres.';

  @override
  String get authCodeWrong => 'Ce code n\'est pas correct.';

  @override
  String authCodeWrongTriesLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Ce code n\'est pas correct. Il vous reste $count essais.',
      one: 'Ce code n\'est pas correct. Il vous reste 1 essai.',
    );
    return '$_temp0';
  }

  @override
  String get authCodeExpired =>
      'Ce code a expiré. Touchez « Envoyer un nouveau code ».';

  @override
  String get authResendCode => 'Envoyer un nouveau code';

  @override
  String authResendCodeIn(int seconds) {
    return 'Nouveau code dans $seconds s';
  }

  @override
  String get verifyTitle => 'Confirmez que c\'est bien vous';

  @override
  String verifySentTo(String where) {
    return 'Nous avons envoyé un code à 6 chiffres à $where. Il expire dans 10 minutes.';
  }

  @override
  String get verifySentToFallback =>
      'le numéro de téléphone ou l\'e-mail utilisé à l\'inscription';

  @override
  String verifyNewCodeSent(String where) {
    return 'Nouveau code envoyé à $where.';
  }

  @override
  String get verifyConfirm => 'Confirmer';

  @override
  String get verifyOtherAccount => 'Utiliser un autre compte';

  @override
  String get forgotTitle => 'Réinitialiser votre mot de passe';

  @override
  String get forgotIntro =>
      'Saisissez l\'e-mail ou le numéro de téléphone utilisé à l\'inscription. Nous vous enverrons un code.';

  @override
  String forgotSent(String login) {
    return 'Si un compte utilise $login, nous lui avons envoyé un code à 6 chiffres. Il expire dans 10 minutes.';
  }

  @override
  String get forgotEnterLogin =>
      'Saisissez votre e-mail ou votre numéro de téléphone.';

  @override
  String get forgotPasswordTooShort =>
      'Utilisez au moins 8 caractères pour le nouveau mot de passe.';

  @override
  String get forgotSendCode => 'Envoyer le code';

  @override
  String get forgotNewPassword => 'Nouveau mot de passe';

  @override
  String get forgotSetPassword => 'Enregistrer le mot de passe';
}
