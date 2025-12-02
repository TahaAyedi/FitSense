import 'app_state.dart';

// Minimal translator used for strings on Profile page.
// Adds English and French translations for the keys used in the profile UI.
class Translator {
  static final Map<String, Map<String, String>> _t = {
    'profile': {'en': 'Profile', 'fr': 'Profil'},
    'hello': {'en': 'Hello', 'fr': 'Bonjour'},
    'profile_management': {
      'en': 'Profile Management',
      'fr': 'Gestion du profil',
    },
    'general_settings': {'en': 'General Settings', 'fr': 'Paramètres généraux'},
    'language_setup': {'en': 'Language Setup', 'fr': 'Langue'},
    'language_sub': {
      'en': 'Choose your preferred language',
      'fr': 'Choisissez votre langue',
    },
    'update_profile': {'en': 'Update Profile', 'fr': 'Modifier le profil'},
    'update_profile_sub': {
      'en': 'Edit your personal information',
      'fr': 'Modifier vos informations personnelles',
    },
    'change_password': {
      'en': 'Change Password',
      'fr': 'Changer le mot de passe',
    },
    'change_password_sub': {
      'en': 'Update your account password',
      'fr': 'Mettre à jour le mot de passe',
    },
    'view_profile_stats': {
      'en': 'View Profile Stats',
      'fr': 'Voir les statistiques',
    },
    'view_profile_stats_sub': {
      'en': 'See your health metrics',
      'fr': 'Voir vos mesures de santé',
    },
    'app_mode': {'en': 'App Mode', 'fr': "Mode de l'application"},
    'dark': {'en': 'Dark', 'fr': 'Sombre'},
    'light': {'en': 'Light', 'fr': 'Clair'},
    'log_out': {'en': 'LOG OUT', 'fr': 'SE DÉCONNECTER'},
    'app_version': {'en': 'FitSense v1.0.0', 'fr': 'FitSense v1.0.0'},
    'profile_management_sub': {
      'en': 'Edit your personal information',
      'fr': 'Modifier vos informations personnelles',
    },
  };

  static String t(String key) {
    final code = appLocale.value.languageCode;
    return _t[key]?[code] ?? _t[key]?['en'] ?? key;
  }
}
