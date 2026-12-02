import '../../../core/constants/app_constants.dart';

/// Kullanıcı ayarları. Tüm değerler `app_settings` tablosunda anahtar/değer
/// olarak saklanır; yeni bir ayar eklendiğinde eski kayıtlar bozulmaz.
class AppSettings {
  const AppSettings({
    required this.pageSize,
    required this.marginTopMm,
    required this.marginRightMm,
    required this.marginBottomMm,
    required this.marginLeftMm,
    required this.defaultFontFamily,
    required this.defaultFontSizePt,
    required this.defaultLineHeight,
    required this.showPageNumbers,
    required this.defaultExportDirectory,
  });

  final String pageSize;
  final double marginTopMm;
  final double marginRightMm;
  final double marginBottomMm;
  final double marginLeftMm;
  final String defaultFontFamily;
  final double defaultFontSizePt;
  final double defaultLineHeight;
  final bool showPageNumbers;
  final String defaultExportDirectory;

  factory AppSettings.defaults({required String exportDirectory}) {
    return AppSettings(
      pageSize: 'A4',
      marginTopMm: 20,
      marginRightMm: 20,
      marginBottomMm: 20,
      marginLeftMm: 20,
      defaultFontFamily: 'Segoe UI',
      defaultFontSizePt: 11,
      defaultLineHeight: 1.4,
      showPageNumbers: true,
      defaultExportDirectory: exportDirectory,
    );
  }

  factory AppSettings.fromKeyValues(
    Map<String, String> values, {
    required AppSettings defaults,
  }) {
    final String pageSize = values['page_size'] ?? defaults.pageSize;
    return AppSettings(
      pageSize: AppConstants.pageSizes.contains(pageSize)
          ? pageSize
          : defaults.pageSize,
      marginTopMm: _doubleOr(
        values['margin_top_mm'],
        defaults.marginTopMm,
        min: 5,
        max: 60,
      ),
      marginRightMm: _doubleOr(
        values['margin_right_mm'],
        defaults.marginRightMm,
        min: 5,
        max: 60,
      ),
      marginBottomMm: _doubleOr(
        values['margin_bottom_mm'],
        defaults.marginBottomMm,
        min: 5,
        max: 60,
      ),
      marginLeftMm: _doubleOr(
        values['margin_left_mm'],
        defaults.marginLeftMm,
        min: 5,
        max: 60,
      ),
      defaultFontFamily:
          values['default_font_family'] ?? defaults.defaultFontFamily,
      defaultFontSizePt: _doubleOr(
        values['default_font_size_pt'],
        defaults.defaultFontSizePt,
        min: 8,
        max: 24,
      ),
      defaultLineHeight: _doubleOr(
        values['default_line_height'],
        defaults.defaultLineHeight,
        min: 1,
        max: 3,
      ),
      showPageNumbers: _boolOr(
        values['show_page_numbers'],
        defaults.showPageNumbers,
      ),
      defaultExportDirectory:
          values['default_export_directory'] ?? defaults.defaultExportDirectory,
    );
  }

  Map<String, String> toKeyValues() {
    return <String, String>{
      'page_size': pageSize,
      'margin_top_mm': marginTopMm.toString(),
      'margin_right_mm': marginRightMm.toString(),
      'margin_bottom_mm': marginBottomMm.toString(),
      'margin_left_mm': marginLeftMm.toString(),
      'default_font_family': defaultFontFamily,
      'default_font_size_pt': defaultFontSizePt.toString(),
      'default_line_height': defaultLineHeight.toString(),
      'show_page_numbers': showPageNumbers ? '1' : '0',
      'default_export_directory': defaultExportDirectory,
    };
  }

  AppSettings copyWith({
    String? pageSize,
    double? marginTopMm,
    double? marginRightMm,
    double? marginBottomMm,
    double? marginLeftMm,
    String? defaultFontFamily,
    double? defaultFontSizePt,
    double? defaultLineHeight,
    bool? showPageNumbers,
    String? defaultExportDirectory,
  }) {
    return AppSettings(
      pageSize: pageSize ?? this.pageSize,
      marginTopMm: marginTopMm ?? this.marginTopMm,
      marginRightMm: marginRightMm ?? this.marginRightMm,
      marginBottomMm: marginBottomMm ?? this.marginBottomMm,
      marginLeftMm: marginLeftMm ?? this.marginLeftMm,
      defaultFontFamily: defaultFontFamily ?? this.defaultFontFamily,
      defaultFontSizePt: defaultFontSizePt ?? this.defaultFontSizePt,
      defaultLineHeight: defaultLineHeight ?? this.defaultLineHeight,
      showPageNumbers: showPageNumbers ?? this.showPageNumbers,
      defaultExportDirectory:
          defaultExportDirectory ?? this.defaultExportDirectory,
    );
  }

  static double _doubleOr(
    String? raw,
    double fallback, {
    required double min,
    required double max,
  }) {
    final double? parsed = double.tryParse(raw ?? '');
    if (parsed == null || parsed.isNaN || parsed.isInfinite) return fallback;
    return parsed.clamp(min, max);
  }

  static bool _boolOr(String? raw, bool fallback) {
    if (raw == null) return fallback;
    return raw == '1' || raw.toLowerCase() == 'true';
  }

  @override
  bool operator ==(Object other) {
    return other is AppSettings &&
        other.pageSize == pageSize &&
        other.marginTopMm == marginTopMm &&
        other.marginRightMm == marginRightMm &&
        other.marginBottomMm == marginBottomMm &&
        other.marginLeftMm == marginLeftMm &&
        other.defaultFontFamily == defaultFontFamily &&
        other.defaultFontSizePt == defaultFontSizePt &&
        other.defaultLineHeight == defaultLineHeight &&
        other.showPageNumbers == showPageNumbers &&
        other.defaultExportDirectory == defaultExportDirectory;
  }

  @override
  int get hashCode => Object.hash(
    pageSize,
    marginTopMm,
    marginRightMm,
    marginBottomMm,
    marginLeftMm,
    defaultFontFamily,
    defaultFontSizePt,
    defaultLineHeight,
    showPageNumbers,
    defaultExportDirectory,
  );
}
