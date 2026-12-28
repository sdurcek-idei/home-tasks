import 'package:flutter/material.dart';
import '../services/localization_service.dart';

class LanguageProvider extends ChangeNotifier {
  String _languageCode = LocalizationService.defaultLanguage;

  String get languageCode => _languageCode;

  void setLanguage(String code) {
    if (code == 'en' || code == 'sk') {
      _languageCode = code;
      notifyListeners();
    }
  }

  /// Translates a key based on the current active language
  String translate(String key) {
    return LocalizationService.translate(key, _languageCode);
  }
}
