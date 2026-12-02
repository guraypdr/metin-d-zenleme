import 'dart:async';

import 'package:flutter/foundation.dart';

import '../data/template_repository.dart';
import '../domain/template_summary.dart';

/// Şablon kütüphanesinin liste, arama ve filtre durumu.
class TemplatesController extends ChangeNotifier {
  TemplatesController(this._repository);

  final TemplateRepository _repository;

  List<TemplateSummary> _items = const <TemplateSummary>[];
  List<String> _categories = const <String>[];
  String _search = '';
  String? _category;
  TemplateSort _sort = TemplateSort.updatedDesc;
  bool _isLoading = true;
  String? _errorMessage;
  final Set<String> _busyIds = <String>{};
  Timer? _searchDebounce;
  int _requestId = 0;
  bool _disposed = false;

  List<TemplateSummary> get items => _items;
  List<String> get categories => _categories;
  String get search => _search;
  String? get category => _category;
  TemplateSort get sort => _sort;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  bool get hasFilters => _search.trim().isNotEmpty || _category != null;
  bool isBusy(String id) => _busyIds.contains(id);

  Future<void> load() async {
    if (_disposed) return;
    final int requestId = ++_requestId;
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final List<TemplateSummary> items = await _repository.list(
        search: _search,
        category: _category,
        sort: _sort,
      );
      final List<String> categories = await _repository.categories();
      if (_disposed || requestId != _requestId) return;
      _items = items;
      _categories = categories;
    } catch (error) {
      if (_disposed || requestId != _requestId) return;
      _errorMessage = 'Şablonlar yüklenemedi: $error';
    } finally {
      if (!_disposed && requestId == _requestId) {
        _isLoading = false;
        notifyListeners();
      }
    }
  }

  void setSearch(String value) {
    if (_search == value) return;
    _search = value;
    notifyListeners();
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 250), load);
  }

  void clearSearch() {
    _searchDebounce?.cancel();
    if (_search.isEmpty) return;
    _search = '';
    notifyListeners();
    load();
  }

  void setCategory(String? value) {
    if (_category == value) return;
    _category = value;
    notifyListeners();
    load();
  }

  void setSort(TemplateSort value) {
    if (_sort == value) return;
    _sort = value;
    notifyListeners();
    load();
  }

  void clearFilters() {
    _searchDebounce?.cancel();
    _search = '';
    _category = null;
    notifyListeners();
    load();
  }

  /// Şablonu kopyalar. Hata varsa kullanıcıya gösterilecek metni döndürür.
  Future<String?> duplicate(String id) async {
    return _runAction(id, () async {
      final TemplateRecord record = await _repository.duplicate(id);
      return '“${record.summary.name}” oluşturuldu.';
    });
  }

  Future<String?> toggleActive(TemplateSummary item) async {
    return _runAction(item.id, () async {
      await _repository.setActive(item.id, !item.isActive);
      return item.isActive
          ? '“${item.name}” pasifleştirildi.'
          : '“${item.name}” aktifleştirildi.';
    });
  }

  Future<String?> delete(String id) async {
    return _runAction(id, () async {
      await _repository.delete(id);
      return 'Şablon silindi.';
    });
  }

  Future<String?> _runAction(
    String id,
    Future<String> Function() action,
  ) async {
    if (_busyIds.contains(id)) return null;
    _busyIds.add(id);
    notifyListeners();
    try {
      final String message = await action();
      await load();
      return message;
    } on TemplateException catch (error) {
      return error.message;
    } catch (error) {
      return 'İşlem tamamlanamadı: $error';
    } finally {
      _busyIds.remove(id);
      if (!_disposed) notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _searchDebounce?.cancel();
    super.dispose();
  }
}
