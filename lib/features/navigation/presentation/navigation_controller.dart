import 'package:flutter/foundation.dart';

import '../domain/app_destination.dart';

/// Geçerli sayfayı tutar. Masaüstü kabuğu tek pencere içinde
/// sayfalar arasında geçiş yapar.
///
/// Düzenleyici gibi kaydedilmemiş değişiklik barındıran ekranlar
/// [setLeaveGuard] ile ayrılmadan önce onay isteyebilir.
class NavigationController extends ChangeNotifier {
  AppDestination _current = AppDestination.dashboard;
  String? _templateEditorId;
  int _editorSession = 0;
  Future<bool> Function()? _leaveGuard;
  bool _isNavigating = false;

  AppDestination get current => _current;

  /// Düzenleyicide açılacak şablon; `null` ise yeni şablon.
  String? get templateEditorId => _templateEditorId;

  /// Her düzenleyici açılışında artar; aynı şablon yeniden açıldığında
  /// ekranın sıfırdan kurulmasını sağlar.
  int get editorSession => _editorSession;

  void setLeaveGuard(Future<bool> Function()? guard) {
    _leaveGuard = guard;
  }

  void clearLeaveGuard(Future<bool> Function()? guard) {
    if (identical(_leaveGuard, guard)) _leaveGuard = null;
  }

  Future<void> goTo(AppDestination destination) async {
    if (_isNavigating) return;
    if (destination == AppDestination.templateEditor) {
      await openTemplateEditor();
      return;
    }
    if (_current == destination) return;

    _isNavigating = true;
    try {
      if (!await _canLeave()) return;
      final bool wasEditor = _current == AppDestination.templateEditor;
      _current = destination;
      if (wasEditor) _templateEditorId = null;
      notifyListeners();
    } finally {
      _isNavigating = false;
    }
  }

  /// Şablon düzenleyiciyi açar. [templateId] verilmezse yeni şablon oturumu
  /// başlatılır.
  Future<void> openTemplateEditor({String? templateId}) async {
    if (_isNavigating) return;
    _isNavigating = true;
    try {
      if (!await _canLeave()) return;
      _templateEditorId = templateId;
      _editorSession++;
      _current = AppDestination.templateEditor;
      notifyListeners();
    } finally {
      _isNavigating = false;
    }
  }

  Future<bool> _canLeave() async {
    final Future<bool> Function()? guard = _leaveGuard;
    if (guard == null) return true;
    final bool allowed = await guard();
    return allowed;
  }

  void goToDashboard() => goTo(AppDestination.dashboard);
  void goToMeetings() => goTo(AppDestination.meetings);
  void goToDocuments() => goTo(AppDestination.documents);
  void goToTemplates() => goTo(AppDestination.templates);
  void goToNewTemplate() => openTemplateEditor();
  void goToSettings() => goTo(AppDestination.settings);
}
