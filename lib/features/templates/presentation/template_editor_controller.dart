import 'package:flutter/foundation.dart';

import '../data/template_repository.dart';
import '../domain/block_defaults.dart';
import '../domain/template_document.dart';
import '../domain/template_summary.dart';

/// Tek bir şablonun düzenleme oturumu.
///
/// Tüm blok işlemleri geri al/yinele yığınına yazılır. Metin girişleri
/// 700 ms içinde aynı alanda birleştirilir; böylece her tuş vuruşu ayrı
/// geçmiş kaydı oluşturmaz.
class TemplateEditorController extends ChangeNotifier {
  TemplateEditorController({
    required TemplateRepository repository,
    required String? templateId,
    required TemplatePageSettings defaultPage,
    String defaultCategory = 'Genel',
  }) : _repository = repository,
       _templateId = templateId,
       _document = TemplateDocument.empty(page: defaultPage),
       _category = defaultCategory;

  final TemplateRepository _repository;

  String? _templateId;
  TemplateDocument _document;
  String _name = '';
  String _description = '';
  String _category;
  bool _isActive = true;
  int _version = 0;
  DateTime? _updatedAt;

  bool _isLoading = false;
  String? _loadError;
  bool _isSaving = false;
  String? _saveError;
  String? _selectedBlockId;
  String _savedSignature = '';
  int _revision = 0;

  String _lastCoalesceKey = '';
  DateTime _lastCoalesceAt = DateTime.fromMillisecondsSinceEpoch(0);
  final List<_EditorSnapshot> _undoStack = <_EditorSnapshot>[];
  final List<_EditorSnapshot> _redoStack = <_EditorSnapshot>[];

  // --- Getter'lar ----------------------------------------------------------

  String? get templateId => _templateId;
  bool get isNew => _templateId == null;
  String get name => _name;
  String get description => _description;
  String get category => _category;
  bool get isActive => _isActive;
  int get version => _version;
  DateTime? get updatedAt => _updatedAt;

  bool get isLoading => _isLoading;
  String? get loadError => _loadError;
  bool get isSaving => _isSaving;
  String? get saveError => _saveError;
  String? get selectedBlockId => _selectedBlockId;
  int get revision => _revision;

  TemplateDocument get document => _document;
  TemplatePageSettings get page => _document.page;
  List<TemplateBlock> get blocks => _document.blocks;
  List<TemplateField> get fields => _document.fields;

  bool get canUndo => _undoStack.isNotEmpty;
  bool get canRedo => _redoStack.isNotEmpty;
  bool get hasSelection => selectedBlock != null;

  bool get isDirty => _signature != _savedSignature;
  bool get canSave => !_isSaving && (isNew || isDirty);

  int get selectedIndex {
    final String? id = _selectedBlockId;
    if (id == null) return -1;
    return _document.blocks.indexWhere((TemplateBlock block) => block.id == id);
  }

  TemplateBlock? get selectedBlock {
    final int index = selectedIndex;
    if (index < 0) return null;
    return _document.blocks[index];
  }

  String get statusLabel {
    if (isNew && !isDirty) return 'Yeni şablon';
    if (isDirty) return 'Kaydedilmedi';
    return 'Kaydedildi';
  }

  // --- Yükleme -------------------------------------------------------------

  Future<void> load() async {
    if (_templateId == null || _isLoading) {
      _savedSignature = _signature;
      _isLoading = false;
      notifyListeners();
      return;
    }
    _isLoading = true;
    _loadError = null;
    notifyListeners();

    try {
      final TemplateRecord? record = await _repository.getById(_templateId!);
      if (record == null) {
        throw const TemplateException('Şablon bulunamadı; silinmiş olabilir.');
      }
      _applyRecord(record);
    } on TemplateException catch (error) {
      _loadError = error.message;
    } catch (error) {
      _loadError = 'Şablon açılamadı: $error';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void _applyRecord(TemplateRecord record) {
    _templateId = record.summary.id;
    _name = record.summary.name;
    _description = record.summary.description;
    _category = record.summary.displayCategory;
    _isActive = record.summary.isActive;
    _version = record.summary.version;
    _updatedAt = record.summary.updatedAt;
    _document = record.document;
    _savedSignature = _signature;
    _undoStack.clear();
    _redoStack.clear();
    _selectedBlockId = null;
    _lastCoalesceKey = '';
    _revision++;
  }

  // --- Seçim ---------------------------------------------------------------

  void selectBlock(String? id) {
    if (_selectedBlockId == id) return;
    _selectedBlockId = id;
    notifyListeners();
  }

  // --- Blok işlemleri ------------------------------------------------------

  bool isTypeEnabled(TemplateBlockType type) {
    return type != TemplateBlockType.unknown;
  }

  void addBlock(TemplateBlockType type, {int? index}) {
    if (!isTypeEnabled(type)) return;
    _recordChange();
    final TemplateBlock block = BlockDefaults.create(type);
    final int fallbackIndex = selectedIndex >= 0
        ? selectedIndex + 1
        : _document.blocks.length;
    final int target = (index ?? fallbackIndex).clamp(
      0,
      _document.blocks.length,
    );
    final List<TemplateBlock> updated = List<TemplateBlock>.of(_document.blocks)
      ..insert(target, block);
    _document = _document.copyWith(blocks: updated);
    _selectedBlockId = block.id;
    _revision++;
    _lastCoalesceKey = '';
    notifyListeners();
  }

  void duplicateBlock(String id) {
    final int index = _document.blocks.indexWhere(
      (TemplateBlock block) => block.id == id,
    );
    if (index < 0) return;
    _recordChange();
    final TemplateBlock copy = _document.blocks[index].deepCopy(freshIds: true);
    final List<TemplateBlock> updated = List<TemplateBlock>.of(_document.blocks)
      ..insert(index + 1, copy);
    _document = _document.copyWith(blocks: updated);
    _selectedBlockId = copy.id;
    _revision++;
    _lastCoalesceKey = '';
    notifyListeners();
  }

  void deleteBlock(String id) {
    final int index = _document.blocks.indexWhere(
      (TemplateBlock block) => block.id == id,
    );
    if (index < 0) return;
    _recordChange();
    final List<TemplateBlock> updated = List<TemplateBlock>.of(_document.blocks)
      ..removeAt(index);
    _document = _document.copyWith(blocks: updated);
    if (_selectedBlockId == id) {
      _selectedBlockId = updated.isEmpty
          ? null
          : updated[index.clamp(0, updated.length - 1)].id;
    }
    _revision++;
    _lastCoalesceKey = '';
    notifyListeners();
  }

  void moveBlock(int oldIndex, int newIndex) {
    if (oldIndex < 0 || oldIndex >= _document.blocks.length) return;
    int target = newIndex;
    if (target > oldIndex) target -= 1;
    target = target.clamp(0, _document.blocks.length - 1);
    if (target == oldIndex) return;
    _recordChange();
    final List<TemplateBlock> updated = List<TemplateBlock>.of(
      _document.blocks,
    );
    final TemplateBlock block = updated.removeAt(oldIndex);
    updated.insert(target, block);
    _document = _document.copyWith(blocks: updated);
    _selectedBlockId = block.id;
    _revision++;
    _lastCoalesceKey = '';
    notifyListeners();
  }

  void moveSelectedUp() {
    final int index = selectedIndex;
    if (index > 0) moveBlock(index, index - 1);
  }

  void moveSelectedDown() {
    final int index = selectedIndex;
    if (index >= 0 && index < _document.blocks.length - 1) {
      moveBlock(index, index + 2);
    }
  }

  /// Bloğun tamamını değiştirir. `coalesceKey` verilirse kısa süreli
  /// ardışık düzenlemeler tek geri alma adımında birleşir.
  void updateBlock(
    TemplateBlock block, {
    String? coalesceKey,
    bool structural = false,
  }) {
    final int index = _document.blocks.indexWhere(
      (TemplateBlock item) => item.id == block.id,
    );
    if (index < 0) return;
    if (_document.blocks[index].toJson().toString() ==
        block.toJson().toString()) {
      return;
    }
    _recordChange(coalesceKey: coalesceKey);
    final List<TemplateBlock> updated = List<TemplateBlock>.of(_document.blocks)
      ..[index] = block;
    _document = _document.copyWith(blocks: updated);
    if (structural) _revision++;
    notifyListeners();
  }

  void updateBlockText(String id, String text) {
    final TemplateBlock? block = _findBlock(id);
    if (block == null) return;
    updateBlock(block.copyWith(text: text), coalesceKey: 'text:$id');
  }

  void insertFieldToken(String blockId, String key) {
    final TemplateBlock? block = _findBlock(blockId);
    if (block == null || key.trim().isEmpty) return;
    updateBlock(
      block.copyWith(text: '${block.text}{{${key.trim()}}}'),
      coalesceKey: 'text:$blockId',
    );
  }

  // --- Dinamik alanlar -----------------------------------------------------

  String _availableFieldKey() {
    int index = 1;
    while (fields.any((TemplateField field) => field.key == 'ALAN_$index')) {
      index++;
    }
    return 'ALAN_$index';
  }

  void addField() {
    _recordChange();
    final String key = _availableFieldKey();
    final List<TemplateField> updated = List<TemplateField>.of(fields)
      ..add(
        TemplateField(
          key: key,
          label: 'Yeni alan',
          type: TemplateFieldType.shortText,
        ),
      );
    _document = _document.copyWith(fields: updated);
    _revision++;
    notifyListeners();
  }

  void updateField(TemplateField field) {
    final int index = fields.indexWhere(
      (TemplateField item) => item.key == field.key,
    );
    if (index >= 0) {
      final List<TemplateField> updated = List<TemplateField>.of(fields)
        ..[index] = field;
      _recordChange(coalesceKey: 'field:${field.key}');
      _document = _document.copyWith(fields: updated);
      notifyListeners();
      return;
    }

    final int byOrder = fields.indexWhere(
      (TemplateField item) => item.label == field.label,
    );
    if (byOrder >= 0) {
      final List<TemplateField> updated = List<TemplateField>.of(fields)
        ..[byOrder] = field;
      _recordChange(coalesceKey: 'field:${field.key}');
      _document = _document.copyWith(fields: updated);
      notifyListeners();
    }
  }

  String? setFieldKey(String oldKey, String newKey) {
    const Map<String, String> replacements = <String, String>{
      'İ': 'I',
      'ı': 'I',
      'Ş': 'S',
      'ş': 'S',
      'Ğ': 'G',
      'ğ': 'G',
      'Ü': 'U',
      'ü': 'U',
      'Ö': 'O',
      'ö': 'O',
      'Ç': 'C',
      'ç': 'C',
    };
    final StringBuffer folded = StringBuffer();
    for (final int rune in newKey.trim().toUpperCase().runes) {
      final String character = String.fromCharCode(rune);
      folded.write(replacements[character] ?? character);
    }
    final String normalized = folded
        .toString()
        .replaceAll(RegExp(r'[^A-Z0-9_]'), '_')
        .replaceAll(RegExp(r'_+'), '_');
    if (normalized.isEmpty) return 'Alan anahtarı boş olamaz.';
    if (fields.any(
      (TemplateField field) => field.key == normalized && field.key != oldKey,
    )) {
      return 'Bu alan anahtarı kullanılıyor.';
    }

    final int index = fields.indexWhere(
      (TemplateField field) => field.key == oldKey,
    );
    if (index < 0) return 'Alan bulunamadı.';
    final TemplateField field = fields[index].copyWith(key: normalized);
    final List<TemplateField> updated = List<TemplateField>.of(fields)
      ..[index] = field;
    _recordChange();
    _document = _document.copyWith(fields: updated);

    final List<TemplateBlock> blocks = _replaceFieldKeyInBlocks(
      _document.blocks,
      oldKey,
      normalized,
    );
    _document = _document.copyWith(fields: updated, blocks: blocks);
    notifyListeners();
    return null;
  }

  void deleteField(String key) {
    final List<TemplateField> updated = List<TemplateField>.of(fields)
      ..removeWhere((TemplateField field) => field.key == key);
    _recordChange();
    _document = _document.copyWith(
      fields: updated,
      blocks: _removeFieldReferences(_document.blocks, key),
    );
    notifyListeners();
  }

  List<TemplateBlock> _replaceFieldKeyInBlocks(
    List<TemplateBlock> blocks,
    String oldKey,
    String newKey,
  ) {
    return blocks
        .map(
          (TemplateBlock block) => block.deepCopy().copyWith(
            text: block.text.replaceAll('{{$oldKey}}', '{{$newKey}}'),
            fieldKey: block.fieldKey == oldKey ? newKey : block.fieldKey,
            itemTemplate: _replaceFieldKeyInBlocks(
              block.itemTemplate,
              oldKey,
              newKey,
            ),
            thenBlocks: _replaceFieldKeyInBlocks(
              block.thenBlocks,
              oldKey,
              newKey,
            ),
            elseBlocks: _replaceFieldKeyInBlocks(
              block.elseBlocks,
              oldKey,
              newKey,
            ),
          ),
        )
        .toList(growable: false);
  }

  List<TemplateBlock> _removeFieldReferences(
    List<TemplateBlock> blocks,
    String key,
  ) {
    return blocks
        .where((TemplateBlock block) => block.fieldKey != key)
        .map(
          (TemplateBlock block) => block.deepCopy().copyWith(
            text: block.text.replaceAll('{{$key}}', ''),
            itemTemplate: _removeFieldReferences(block.itemTemplate, key),
            thenBlocks: _removeFieldReferences(block.thenBlocks, key),
            elseBlocks: _removeFieldReferences(block.elseBlocks, key),
          ),
        )
        .toList(growable: false);
  }

  void updateBlockStyle(String id, BlockStyle style) {
    final TemplateBlock? block = _findBlock(id);
    if (block == null) return;
    updateBlock(block.copyWith(style: style), coalesceKey: 'style:$id');
  }

  // --- Sayfa ve üst veri ---------------------------------------------------

  void setPage(TemplatePageSettings settings) {
    _recordChange(coalesceKey: 'page');
    _document = _document.copyWith(page: settings);
    _revision++;
    notifyListeners();
  }

  void setName(String value) {
    if (_name == value) return;
    _recordChange(coalesceKey: 'meta:name');
    _name = value;
    notifyListeners();
  }

  void setDescription(String value) {
    if (_description == value) return;
    _recordChange(coalesceKey: 'meta:description');
    _description = value;
    notifyListeners();
  }

  void setCategory(String value) {
    if (_category == value) return;
    _recordChange(coalesceKey: 'meta:category');
    _category = value;
    notifyListeners();
  }

  void setActive(bool value) {
    if (_isActive == value) return;
    _recordChange();
    _isActive = value;
    notifyListeners();
  }

  // --- Geri al / yinele ----------------------------------------------------

  void undo() {
    if (_undoStack.isEmpty) return;
    final _EditorSnapshot snapshot = _undoStack.removeLast();
    _redoStack.add(_snapshot());
    _applySnapshot(snapshot);
    _revision++;
    _lastCoalesceKey = '';
    notifyListeners();
  }

  void redo() {
    if (_redoStack.isEmpty) return;
    final _EditorSnapshot snapshot = _redoStack.removeLast();
    _undoStack.add(_snapshot());
    _applySnapshot(snapshot);
    _revision++;
    _lastCoalesceKey = '';
    notifyListeners();
  }

  // --- Kaydetme ------------------------------------------------------------

  Future<bool> save() async {
    if (_isSaving) return false;
    _saveError = null;

    final String cleanName = _name.trim();
    if (cleanName.isEmpty) {
      _saveError = 'Kaydetmek için bir şablon adı girin.';
      notifyListeners();
      return false;
    }
    if (cleanName.length > 120) {
      _saveError = 'Şablon adı en fazla 120 karakter olabilir.';
      notifyListeners();
      return false;
    }

    _isSaving = true;
    notifyListeners();
    try {
      if (await _repository.isNameTaken(cleanName, excludeId: _templateId)) {
        _saveError = 'Bu ada sahip bir şablon zaten var.';
        return false;
      }

      final TemplateRecord record = _templateId == null
          ? await _repository.create(
              name: cleanName,
              description: _description,
              category: _category,
              document: _document,
              isActive: _isActive,
            )
          : await _repository.update(
              id: _templateId!,
              name: cleanName,
              description: _description,
              category: _category,
              document: _document,
              isActive: _isActive,
            );

      _templateId = record.summary.id;
      _name = record.summary.name;
      _category = record.summary.displayCategory;
      _version = record.summary.version;
      _updatedAt = record.summary.updatedAt;
      _savedSignature = _signature;
      _lastCoalesceKey = '';
      return true;
    } on TemplateException catch (error) {
      _saveError = error.message;
      return false;
    } catch (error) {
      _saveError = 'Şablon kaydedilemedi: $error';
      return false;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  // --- İç yardımcılar ------------------------------------------------------

  TemplateBlock? _findBlock(String id) {
    for (final TemplateBlock block in _document.blocks) {
      if (block.id == id) return block;
    }
    return null;
  }

  String get _signature {
    return '${_document.toJsonString()}\u0000$_name\u0000$_description'
        '\u0000$_category\u0000${_isActive ? 1 : 0}';
  }

  _EditorSnapshot _snapshot() {
    return _EditorSnapshot(
      document: _document,
      name: _name,
      description: _description,
      category: _category,
      isActive: _isActive,
      selectedBlockId: _selectedBlockId,
    );
  }

  void _applySnapshot(_EditorSnapshot snapshot) {
    _document = snapshot.document;
    _name = snapshot.name;
    _description = snapshot.description;
    _category = snapshot.category;
    _isActive = snapshot.isActive;
    _selectedBlockId = snapshot.selectedBlockId;
  }

  void _recordChange({String? coalesceKey}) {
    final DateTime now = DateTime.now();
    final bool coalesce =
        coalesceKey != null &&
        coalesceKey == _lastCoalesceKey &&
        now.difference(_lastCoalesceAt) < const Duration(milliseconds: 700);
    if (!coalesce) {
      _undoStack.add(_snapshot());
      if (_undoStack.length > 60) _undoStack.removeAt(0);
      _redoStack.clear();
    }
    _lastCoalesceKey = coalesceKey ?? '';
    _lastCoalesceAt = now;
  }
}

class _EditorSnapshot {
  const _EditorSnapshot({
    required this.document,
    required this.name,
    required this.description,
    required this.category,
    required this.isActive,
    required this.selectedBlockId,
  });

  final TemplateDocument document;
  final String name;
  final String description;
  final String category;
  final bool isActive;
  final String? selectedBlockId;
}
