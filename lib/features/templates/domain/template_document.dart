import 'dart:convert';
import 'dart:math' as math;

import '../../../core/utils/id_generator.dart';

/// Blok hizalaması. Düzenleyici ve çıktı motorları aynı değerleri kullanır.
enum BlockAlignment {
  left('left'),
  center('center'),
  right('right'),
  justify('justify');

  const BlockAlignment(this.id);

  final String id;

  static BlockAlignment fromId(Object? value) {
    final String id = value?.toString() ?? '';
    return BlockAlignment.values.firstWhere(
      (BlockAlignment alignment) => alignment.id == id,
      orElse: () => BlockAlignment.left,
    );
  }
}

/// Şablon içinde kullanılabilen blok türleri.
enum TemplateBlockType {
  heading('heading'),
  paragraph('paragraph'),
  field('field'),
  table('table'),
  list('list'),
  decisions('decisions'),
  repeatable('repeatable'),
  conditional('conditional'),
  pageBreak('pageBreak'),
  spacer('spacer'),
  divider('divider'),
  unknown('unknown');

  const TemplateBlockType(this.id);

  final String id;

  static TemplateBlockType fromId(Object? value) {
    final String id = value?.toString() ?? '';
    return TemplateBlockType.values.firstWhere(
      (TemplateBlockType type) => type.id == id,
      orElse: () => TemplateBlockType.unknown,
    );
  }
}

/// Dinamik alan türleri. Aşama 3'te yalnızca model hazırdır; alan editörü
/// Aşama 4'te etkinleşir.
enum TemplateFieldType {
  shortText('shortText'),
  longText('longText'),
  date('date'),
  time('time'),
  number('number'),
  select('select'),
  multiSelect('multiSelect'),
  boolean('boolean'),
  person('person'),
  student('student'),
  autoText('autoText');

  const TemplateFieldType(this.id);

  final String id;

  static TemplateFieldType fromId(Object? value) {
    final String id = value?.toString() ?? '';
    return TemplateFieldType.values.firstWhere(
      (TemplateFieldType type) => type.id == id,
      orElse: () => TemplateFieldType.shortText,
    );
  }
}

/// Metin bloğunun görünüm ayarları.
class BlockStyle {
  const BlockStyle({
    this.fontSizePt,
    this.bold = false,
    this.italic = false,
    this.underline = false,
    this.align = BlockAlignment.left,
    this.color = '#1B1F2A',
    this.spaceBeforeMm = 0,
    this.spaceAfterMm = 0,
    this.lineHeight,
  });

  final double? fontSizePt;
  final bool bold;
  final bool italic;
  final bool underline;
  final BlockAlignment align;
  final String color;
  final double spaceBeforeMm;
  final double spaceAfterMm;
  final double? lineHeight;

  BlockStyle copyWith({
    double? fontSizePt,
    bool clearFontSize = false,
    bool? bold,
    bool? italic,
    bool? underline,
    BlockAlignment? align,
    String? color,
    double? spaceBeforeMm,
    double? spaceAfterMm,
    double? lineHeight,
    bool clearLineHeight = false,
  }) {
    return BlockStyle(
      fontSizePt: clearFontSize ? null : (fontSizePt ?? this.fontSizePt),
      bold: bold ?? this.bold,
      italic: italic ?? this.italic,
      underline: underline ?? this.underline,
      align: align ?? this.align,
      color: color ?? this.color,
      spaceBeforeMm: spaceBeforeMm ?? this.spaceBeforeMm,
      spaceAfterMm: spaceAfterMm ?? this.spaceAfterMm,
      lineHeight: clearLineHeight ? null : (lineHeight ?? this.lineHeight),
    );
  }

  Map<String, Object?> toJson() {
    return <String, Object?>{
      if (fontSizePt != null) 'fontSizePt': fontSizePt,
      'bold': bold,
      'italic': italic,
      'underline': underline,
      'align': align.id,
      'color': color,
      'spaceBeforeMm': spaceBeforeMm,
      'spaceAfterMm': spaceAfterMm,
      if (lineHeight != null) 'lineHeight': lineHeight,
    };
  }

  factory BlockStyle.fromJson(Object? value) {
    final Map<String, Object?> json = TemplateDocument.asMap(value);
    return BlockStyle(
      fontSizePt: TemplateDocument.asDoubleOrNull(json['fontSizePt']),
      bold: TemplateDocument.asBool(json['bold']),
      italic: TemplateDocument.asBool(json['italic']),
      underline: TemplateDocument.asBool(json['underline']),
      align: BlockAlignment.fromId(json['align']),
      color: TemplateDocument.asColor(json['color'], fallback: '#1B1F2A'),
      spaceBeforeMm: TemplateDocument.asDouble(json['spaceBeforeMm']),
      spaceAfterMm: TemplateDocument.asDouble(json['spaceAfterMm']),
      lineHeight: TemplateDocument.asDoubleOrNull(json['lineHeight']),
    );
  }
}

/// Koşullu içerik bloğunun karşılaştırma tanımı.
class TemplateCondition {
  const TemplateCondition({
    this.left = '',
    this.operator = 'isNotEmpty',
    this.right,
  });

  final String left;
  final String operator;
  final String? right;

  TemplateCondition copyWith({String? left, String? operator, String? right}) {
    return TemplateCondition(
      left: left ?? this.left,
      operator: operator ?? this.operator,
      right: right ?? this.right,
    );
  }

  Map<String, Object?> toJson() => <String, Object?>{
    'left': left,
    'operator': operator,
    if (right != null) 'right': right,
  };

  factory TemplateCondition.fromJson(Object? value) {
    final Map<String, Object?> json = TemplateDocument.asMap(value);
    return TemplateCondition(
      left: json['left']?.toString() ?? '',
      operator: json['operator']?.toString() ?? 'isNotEmpty',
      right: json['right']?.toString(),
    );
  }
}

/// Şablonun tek bir yapı taşı. Bloklar JSON olarak saklanır; tipe göre
/// yalnızca ilgili alanlar serileştirilir.
class TemplateBlock {
  const TemplateBlock({
    required this.id,
    required this.type,
    this.text = '',
    this.fieldKey = '',
    this.style = const BlockStyle(),
    this.tableRows = const <List<String>>[],
    this.tableHeader = true,
    this.tableBorder = true,
    this.ordered = false,
    this.items = const <String>[],
    this.autoNumbering = true,
    this.numberingPrefix = 'Karar',
    this.repeatSource = 'participants',
    this.itemTemplate = const <TemplateBlock>[],
    this.emptyText = '',
    this.condition = const TemplateCondition(),
    this.thenBlocks = const <TemplateBlock>[],
    this.elseBlocks = const <TemplateBlock>[],
    this.heightMm = 6,
    this.thickness = 0.5,
    this.color = '#D6DAE6',
    this.originalType = '',
  });

  final String id;
  final TemplateBlockType type;
  final String text;
  final String fieldKey;
  final BlockStyle style;

  final List<List<String>> tableRows;
  final bool tableHeader;
  final bool tableBorder;

  final bool ordered;
  final List<String> items;
  final bool autoNumbering;
  final String numberingPrefix;

  final String repeatSource;
  final List<TemplateBlock> itemTemplate;
  final String emptyText;
  final TemplateCondition condition;
  final List<TemplateBlock> thenBlocks;
  final List<TemplateBlock> elseBlocks;

  final double heightMm;
  final double thickness;
  final String color;

  /// Bilinmeyen bir blok türü okunduğunda özgün adı korunur.
  final String originalType;

  bool get isTextual =>
      type == TemplateBlockType.heading ||
      type == TemplateBlockType.paragraph ||
      type == TemplateBlockType.field;

  TemplateBlock copyWith({
    String? id,
    TemplateBlockType? type,
    String? text,
    String? fieldKey,
    BlockStyle? style,
    List<List<String>>? tableRows,
    bool? tableHeader,
    bool? tableBorder,
    bool? ordered,
    List<String>? items,
    bool? autoNumbering,
    String? numberingPrefix,
    String? repeatSource,
    List<TemplateBlock>? itemTemplate,
    String? emptyText,
    TemplateCondition? condition,
    List<TemplateBlock>? thenBlocks,
    List<TemplateBlock>? elseBlocks,
    double? heightMm,
    double? thickness,
    String? color,
    String? originalType,
  }) {
    return TemplateBlock(
      id: id ?? this.id,
      type: type ?? this.type,
      text: text ?? this.text,
      fieldKey: fieldKey ?? this.fieldKey,
      style: style ?? this.style,
      tableRows: tableRows ?? this.tableRows,
      tableHeader: tableHeader ?? this.tableHeader,
      tableBorder: tableBorder ?? this.tableBorder,
      ordered: ordered ?? this.ordered,
      items: items ?? this.items,
      autoNumbering: autoNumbering ?? this.autoNumbering,
      numberingPrefix: numberingPrefix ?? this.numberingPrefix,
      repeatSource: repeatSource ?? this.repeatSource,
      itemTemplate: itemTemplate ?? this.itemTemplate,
      emptyText: emptyText ?? this.emptyText,
      condition: condition ?? this.condition,
      thenBlocks: thenBlocks ?? this.thenBlocks,
      elseBlocks: elseBlocks ?? this.elseBlocks,
      heightMm: heightMm ?? this.heightMm,
      thickness: thickness ?? this.thickness,
      color: color ?? this.color,
      originalType: originalType ?? this.originalType,
    );
  }

  /// Blokları (varsa iç içe olanlar dahil) yeni kimliklerle kopyalar.
  TemplateBlock deepCopy({bool freshIds = false, int depth = 0}) {
    if (depth > 12) return this;
    String newId() =>
        freshIds ? IdGenerator.newId(prefix: 'blk') : id;
    return TemplateBlock(
      id: newId(),
      type: type,
      text: text,
      fieldKey: fieldKey,
      style: style,
      tableRows: tableRows
          .map((List<String> row) => List<String>.of(row))
          .toList(growable: false),
      tableHeader: tableHeader,
      tableBorder: tableBorder,
      ordered: ordered,
      items: List<String>.of(items),
      autoNumbering: autoNumbering,
      numberingPrefix: numberingPrefix,
      repeatSource: repeatSource,
      itemTemplate: itemTemplate
          .map(
            (TemplateBlock block) =>
                block.deepCopy(freshIds: freshIds, depth: depth + 1),
          )
          .toList(growable: false),
      emptyText: emptyText,
      condition: condition,
      thenBlocks: thenBlocks
          .map(
            (TemplateBlock block) =>
                block.deepCopy(freshIds: freshIds, depth: depth + 1),
          )
          .toList(growable: false),
      elseBlocks: elseBlocks
          .map(
            (TemplateBlock block) =>
                block.deepCopy(freshIds: freshIds, depth: depth + 1),
          )
          .toList(growable: false),
      heightMm: heightMm,
      thickness: thickness,
      color: color,
      originalType: originalType,
    );
  }

  Map<String, Object?> toJson() {
    final Map<String, Object?> json = <String, Object?>{
      'id': id,
      'type': type.id,
    };
    switch (type) {
      case TemplateBlockType.heading:
      case TemplateBlockType.paragraph:
        json['text'] = text;
        json['style'] = style.toJson();
      case TemplateBlockType.field:
        json['fieldKey'] = fieldKey;
        json['style'] = style.toJson();
      case TemplateBlockType.table:
        json['rows'] = tableRows;
        json['headerRow'] = tableHeader;
        json['border'] = tableBorder;
        json['style'] = style.toJson();
      case TemplateBlockType.list:
        json['ordered'] = ordered;
        json['items'] = items;
        json['style'] = style.toJson();
      case TemplateBlockType.decisions:
        json['numbering'] = autoNumbering ? 'auto' : 'manual';
        json['prefix'] = numberingPrefix;
        json['items'] = items;
        json['style'] = style.toJson();
      case TemplateBlockType.repeatable:
        json['source'] = repeatSource;
        json['itemTemplate'] = itemTemplate
            .map((TemplateBlock block) => block.toJson())
            .toList(growable: false);
        json['emptyText'] = emptyText;
        json['style'] = style.toJson();
      case TemplateBlockType.conditional:
        json['condition'] = condition.toJson();
        json['then'] = thenBlocks
            .map((TemplateBlock block) => block.toJson())
            .toList(growable: false);
        json['else'] = elseBlocks
            .map((TemplateBlock block) => block.toJson())
            .toList(growable: false);
      case TemplateBlockType.pageBreak:
        break;
      case TemplateBlockType.spacer:
        json['heightMm'] = heightMm;
      case TemplateBlockType.divider:
        json['thickness'] = thickness;
        json['color'] = color;
      case TemplateBlockType.unknown:
        json['originalType'] = originalType;
    }
    return json;
  }

  factory TemplateBlock.fromJson(Object? value) {
    final Map<String, Object?> json = TemplateDocument.asMap(value);
    final TemplateBlockType type = TemplateBlockType.fromId(json['type']);
    return TemplateBlock(
      id: json['id']?.toString().isNotEmpty == true
          ? json['id']!.toString()
          : IdGenerator.newId(prefix: 'blk'),
      type: type,
      text: json['text']?.toString() ?? '',
      fieldKey: json['fieldKey']?.toString() ?? '',
      style: BlockStyle.fromJson(json['style']),
      tableRows: _parseRows(json['rows']),
      tableHeader: json['headerRow'] == null
          ? true
          : TemplateDocument.asBool(json['headerRow']),
      tableBorder: json['border'] == null
          ? true
          : TemplateDocument.asBool(json['border']),
      ordered: TemplateDocument.asBool(json['ordered']),
      items: TemplateDocument.asStringList(json['items']),
      autoNumbering: json['numbering'] == null
          ? true
          : json['numbering']?.toString() != 'manual',
      numberingPrefix: json['prefix']?.toString() ?? 'Karar',
      repeatSource: json['source']?.toString() ?? 'participants',
      itemTemplate: TemplateDocument.asBlocks(json['itemTemplate']),
      emptyText: json['emptyText']?.toString() ?? '',
      condition: TemplateCondition.fromJson(json['condition']),
      thenBlocks: TemplateDocument.asBlocks(json['then']),
      elseBlocks: TemplateDocument.asBlocks(json['else']),
      heightMm: TemplateDocument.asDouble(json['heightMm'], fallback: 6),
      thickness: TemplateDocument.asDouble(json['thickness'], fallback: 0.5),
      color: TemplateDocument.asColor(json['color'], fallback: '#D6DAE6'),
      originalType: json['originalType']?.toString() ?? '',
    );
  }

  static List<List<String>> _parseRows(Object? value) {
    if (value is! List) return const <List<String>>[];
    return value
        .map((Object? row) {
          if (row is! List) return const <String>[];
          return row.map((Object? cell) {
            if (cell is Map) {
              return cell['text']?.toString() ?? '';
            }
            return cell?.toString() ?? '';
          }).toList(growable: false);
        })
        .toList(growable: false);
  }
}

/// Şablonun sayfa ve varsayılan metin ayarları.
class TemplatePageSettings {
  const TemplatePageSettings({
    this.size = 'A4',
    this.landscape = false,
    this.marginTopMm = 20,
    this.marginRightMm = 20,
    this.marginBottomMm = 20,
    this.marginLeftMm = 20,
    this.fontFamily = 'Segoe UI',
    this.fontSizePt = 11,
    this.lineHeight = 1.4,
    this.showPageNumbers = true,
    this.footerText = '',
  });

  final String size;
  final bool landscape;
  final double marginTopMm;
  final double marginRightMm;
  final double marginBottomMm;
  final double marginLeftMm;
  final String fontFamily;
  final double fontSizePt;
  final double lineHeight;
  final bool showPageNumbers;
  final String footerText;

  static const double _mmPerInch = 25.4;

  double get widthMm {
    final double base = switch (size) {
      'Letter' => 215.9,
      _ => 210.0,
    };
    return landscape ? _heightMmFor(size) : base;
  }

  double get heightMm => landscape ? _widthMmFor(size) : _heightMmFor(size);

  double get widthPx => widthMm * 96 / _mmPerInch;

  double get heightPx => heightMm * 96 / _mmPerInch;

  static double _widthMmFor(String size) => size == 'Letter' ? 215.9 : 210.0;

  static double _heightMmFor(String size) => size == 'Letter' ? 279.4 : 297.0;

  TemplatePageSettings copyWith({
    String? size,
    bool? landscape,
    double? marginTopMm,
    double? marginRightMm,
    double? marginBottomMm,
    double? marginLeftMm,
    String? fontFamily,
    double? fontSizePt,
    double? lineHeight,
    bool? showPageNumbers,
    String? footerText,
  }) {
    return TemplatePageSettings(
      size: size ?? this.size,
      landscape: landscape ?? this.landscape,
      marginTopMm: marginTopMm ?? this.marginTopMm,
      marginRightMm: marginRightMm ?? this.marginRightMm,
      marginBottomMm: marginBottomMm ?? this.marginBottomMm,
      marginLeftMm: marginLeftMm ?? this.marginLeftMm,
      fontFamily: fontFamily ?? this.fontFamily,
      fontSizePt: fontSizePt ?? this.fontSizePt,
      lineHeight: lineHeight ?? this.lineHeight,
      showPageNumbers: showPageNumbers ?? this.showPageNumbers,
      footerText: footerText ?? this.footerText,
    );
  }

  Map<String, Object?> toJson() {
    return <String, Object?>{
      'size': size,
      'orientation': landscape ? 'landscape' : 'portrait',
      'marginsMm': <String, Object?>{
        'top': marginTopMm,
        'right': marginRightMm,
        'bottom': marginBottomMm,
        'left': marginLeftMm,
      },
      'defaultTextStyle': <String, Object?>{
        'fontFamily': fontFamily,
        'fontSizePt': fontSizePt,
        'lineHeight': lineHeight,
      },
      'footer': <String, Object?>{
        'showPageNumbers': showPageNumbers,
        'text': footerText,
      },
    };
  }

  factory TemplatePageSettings.fromJson(Object? value) {
    final Map<String, Object?> json = TemplateDocument.asMap(value);
    final Map<String, Object?> margins = TemplateDocument.asMap(
      json['marginsMm'],
    );
    final Map<String, Object?> textStyle = TemplateDocument.asMap(
      json['defaultTextStyle'],
    );
    final Map<String, Object?> footer = TemplateDocument.asMap(json['footer']);
    final String size = json['size']?.toString() == 'Letter'
        ? 'Letter'
        : 'A4';
    return TemplatePageSettings(
      size: size,
      landscape: json['orientation']?.toString() == 'landscape',
      marginTopMm: TemplateDocument.asDouble(margins['top'], fallback: 20),
      marginRightMm: TemplateDocument.asDouble(
        margins['right'],
        fallback: 20,
      ),
      marginBottomMm: TemplateDocument.asDouble(
        margins['bottom'],
        fallback: 20,
      ),
      marginLeftMm: TemplateDocument.asDouble(margins['left'], fallback: 20),
      fontFamily: textStyle['fontFamily']?.toString() ?? 'Segoe UI',
      fontSizePt: TemplateDocument.asDouble(
        textStyle['fontSizePt'],
        fallback: 11,
      ),
      lineHeight: TemplateDocument.asDouble(
        textStyle['lineHeight'],
        fallback: 1.4,
      ),
      showPageNumbers: footer['showPageNumbers'] == null
          ? true
          : TemplateDocument.asBool(footer['showPageNumbers']),
      footerText: footer['text']?.toString() ?? '',
    );
  }
}

/// Şablonun dinamik alan tanımı.
class TemplateField {
  const TemplateField({
    required this.key,
    required this.label,
    this.type = TemplateFieldType.shortText,
    this.required = false,
    this.defaultValue,
    this.description = '',
    this.options = const <String>[],
    this.config = const <String, Object?>{},
  });

  final String key;
  final String label;
  final TemplateFieldType type;
  final bool required;
  final String? defaultValue;
  final String description;
  final List<String> options;
  final Map<String, Object?> config;

  TemplateField copyWith({
    String? key,
    String? label,
    TemplateFieldType? type,
    bool? required,
    String? defaultValue,
    bool clearDefault = false,
    String? description,
    List<String>? options,
    Map<String, Object?>? config,
  }) {
    return TemplateField(
      key: key ?? this.key,
      label: label ?? this.label,
      type: type ?? this.type,
      required: required ?? this.required,
      defaultValue: clearDefault ? null : (defaultValue ?? this.defaultValue),
      description: description ?? this.description,
      options: options ?? this.options,
      config: config ?? this.config,
    );
  }

  Map<String, Object?> toJson() => <String, Object?>{
    'key': key,
    'label': label,
    'type': type.id,
    'required': required,
    'defaultValue': defaultValue,
    'description': description,
    'options': options,
    'config': config,
  };

  factory TemplateField.fromJson(Object? value) {
    final Map<String, Object?> json = TemplateDocument.asMap(value);
    return TemplateField(
      key: json['key']?.toString() ?? '',
      label: json['label']?.toString() ?? '',
      type: TemplateFieldType.fromId(json['type']),
      required: TemplateDocument.asBool(json['required']),
      defaultValue: json['defaultValue']?.toString(),
      description: json['description']?.toString() ?? '',
      options: TemplateDocument.asStringList(json['options']),
      config: TemplateDocument.asMap(json['config']),
    );
  }
}

/// Bir şablonun tüm içeriği: sayfa ayarları, dinamik alanlar ve bloklar.
class TemplateDocument {
  const TemplateDocument({
    this.schemaVersion = 1,
    this.page = const TemplatePageSettings(),
    this.fields = const <TemplateField>[],
    this.blocks = const <TemplateBlock>[],
  });

  final int schemaVersion;
  final TemplatePageSettings page;
  final List<TemplateField> fields;
  final List<TemplateBlock> blocks;

  static const int supportedSchemaVersion = 1;

  static TemplateDocument empty({TemplatePageSettings page = const TemplatePageSettings()}) {
    return TemplateDocument(page: page);
  }

  TemplateDocument copyWith({
    TemplatePageSettings? page,
    List<TemplateField>? fields,
    List<TemplateBlock>? blocks,
  }) {
    return TemplateDocument(
      schemaVersion: schemaVersion,
      page: page ?? this.page,
      fields: fields ?? this.fields,
      blocks: blocks ?? this.blocks,
    );
  }

  Map<String, Object?> toJson() => <String, Object?>{
    'schemaVersion': schemaVersion,
    'page': page.toJson(),
    'fields': fields.map((TemplateField field) => field.toJson()).toList(),
    'blocks': blocks.map((TemplateBlock block) => block.toJson()).toList(),
  };

  String toJsonString() => jsonEncode(toJson());

  factory TemplateDocument.fromJson(Object? value) {
    final Map<String, Object?> json = asMap(value);
    final Object? rawFields = json['fields'];
    final Object? rawBlocks = json['blocks'];
    return TemplateDocument(
      schemaVersion: (json['schemaVersion'] is num)
          ? (json['schemaVersion']! as num).toInt()
          : supportedSchemaVersion,
      page: TemplatePageSettings.fromJson(json['page']),
      fields: rawFields is List
          ? rawFields
                .whereType<Object?>()
                .map((Object? item) => TemplateField.fromJson(item))
                .toList(growable: false)
          : const <TemplateField>[],
      blocks: asBlocks(rawBlocks),
    );
  }

  static TemplateDocument parse(String source) {
    final Object? decoded = jsonDecode(source);
    return TemplateDocument.fromJson(decoded);
  }

  /// Bozuk içerikte çökmeden raporlamak için güvenli ayrıştırma.
  static TemplateDocument? tryParse(Object? source) {
    if (source is! String || source.trim().isEmpty) return null;
    try {
      return TemplateDocument.parse(source);
    } on FormatException {
      return null;
    } on Object {
      return null;
    }
  }

  TemplateDocument deepCopyWithFreshIds() {
    return TemplateDocument(
      schemaVersion: schemaVersion,
      page: page,
      fields: List<TemplateField>.of(fields),
      blocks: blocks
          .map((TemplateBlock block) => block.deepCopy(freshIds: true))
          .toList(growable: false),
    );
  }

  // --- Tolerant JSON yardımcıları -----------------------------------------

  static Map<String, Object?> asMap(Object? value) {
    if (value is Map<String, Object?>) return value;
    if (value is Map) {
      return value.map<String, Object?>(
        (Object? key, Object? item) => MapEntry<String, Object?>(
          key?.toString() ?? '',
          item,
        ),
      );
    }
    return const <String, Object?>{};
  }

  static List<TemplateBlock> asBlocks(Object? value) {
    if (value is! List) return const <TemplateBlock>[];
    return value
        .map((Object? item) => TemplateBlock.fromJson(item))
        .toList(growable: false);
  }

  static List<String> asStringList(Object? value) {
    if (value is! List) return const <String>[];
    return value
        .map((Object? item) => item?.toString() ?? '')
        .toList(growable: false);
  }

  static bool asBool(Object? value, {bool fallback = false}) {
    if (value is bool) return value;
    if (value is num) return value != 0;
    if (value is String) {
      final String normalized = value.toLowerCase();
      return normalized == '1' || normalized == 'true';
    }
    return fallback;
  }

  static double asDouble(Object? value, {double fallback = 0}) {
    if (value is num) return value.toDouble();
    if (value is String) {
      final double? parsed = double.tryParse(value.replaceAll(',', '.'));
      if (parsed != null) return parsed;
    }
    return fallback;
  }

  static double? asDoubleOrNull(Object? value) {
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value.replaceAll(',', '.'));
    return null;
  }

  static String asColor(Object? value, {required String fallback}) {
    final String? text = value?.toString();
    if (text == null || text.isEmpty) return fallback;
    return text;
  }

  /// İki nokta arasındaki mm değerini düzenleyici pikseline çevirir.
  static double mmToPx(double mm) => mm * 96 / 25.4;

  /// Sayfa yüksekliğine sığdırmak için gereken ölçeği hesaplar.
  static double fitScale({
    required double availableWidth,
    required double pageWidth,
    double min = 0.25,
    double max = 2,
  }) {
    if (availableWidth <= 0 || pageWidth <= 0) return 1;
    return (availableWidth / pageWidth).clamp(min, max);
  }

  /// Metin yüksekliği tahmini; düzenleyicide sayfa taşma uyarısı için.
  static double estimateTextHeightMm({
    required String text,
    required double widthPx,
    required double fontSizePt,
    required double lineHeight,
  }) {
    if (text.isEmpty || widthPx <= 0) return fontSizePt * lineHeight * 0.3528;
    final double averageCharWidth = fontSizePt * 0.5 * 96 / 72;
    final int charsPerLine = math.max(1, (widthPx / averageCharWidth).floor());
    final int explicitLines = text.split('\n').length;
    final int lines = math.max(
      explicitLines,
      (text.length / charsPerLine).ceil(),
    );
    final double lineHeightPx = fontSizePt * 96 / 72 * lineHeight;
    return lines * lineHeightPx * 25.4 / 96;
  }
}
