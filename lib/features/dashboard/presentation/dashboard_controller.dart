import 'package:flutter/foundation.dart';

import '../data/dashboard_repository.dart';
import '../domain/dashboard_snapshot.dart';

/// Ana ekran verisinin yükleme durumu.
class DashboardController extends ChangeNotifier {
  DashboardController(this._repository);

  final DashboardRepository _repository;

  DashboardSnapshot? _snapshot;
  bool _isLoading = true;
  String? _errorMessage;
  bool _disposed = false;

  DashboardSnapshot? get snapshot => _snapshot;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  Future<void> load() async {
    if (_disposed) return;
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _snapshot = await _repository.load();
    } catch (error) {
      _errorMessage = 'Özet bilgiler yüklenemedi: $error';
      _snapshot ??= DashboardSnapshot.empty;
    } finally {
      _isLoading = false;
      if (!_disposed) notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
