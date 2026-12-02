import 'package:flutter/foundation.dart';

import '../data/settings_repository.dart';
import '../domain/app_settings.dart';

/// Ayarların yüklenmesi ve kaydedilmesi durumunu yönetir.
class SettingsController extends ChangeNotifier {
  SettingsController({
    required SettingsRepository repository,
    required AppSettings defaults,
  }) : _repository = repository,
       _defaults = defaults,
       _settings = defaults;

  final SettingsRepository _repository;
  final AppSettings _defaults;

  AppSettings _settings;
  bool _isLoading = true;
  bool _isSaving = false;
  String? _errorMessage;
  DateTime? _lastSavedAt;

  AppSettings get settings => _settings;
  AppSettings get defaults => _defaults;
  bool get isLoading => _isLoading;
  bool get isSaving => _isSaving;
  String? get errorMessage => _errorMessage;
  DateTime? get lastSavedAt => _lastSavedAt;

  Future<void> load() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _settings = await _repository.load(defaults: _defaults);
    } catch (error) {
      _errorMessage = 'Ayarlar yüklenemedi: $error';
      _settings = _defaults;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> save(AppSettings next) async {
    if (_isSaving) return false;
    _isSaving = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _repository.save(next);
      _settings = next;
      _lastSavedAt = DateTime.now();
      return true;
    } catch (error) {
      _errorMessage = 'Ayarlar kaydedilemedi: $error';
      return false;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }
}
