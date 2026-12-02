/// Uygulama genelinde kullanılan sabit değerler.
abstract final class AppConstants {
  static const String appName = 'Tutanak Stüdyosu';
  static const String appTagline = 'Toplantı ve belge yönetimi';
  static const String appVersion = '1.0.0';

  static const String databaseFileName = 'tutanak.db';
  static const String backupFilePrefix = 'tutanak_yedek_';
  static const int maxAutomaticBackups = 10;

  static const double sidebarWidth = 252;
  static const double contentMaxWidth = 1440;
  static const double desktopMinWidth = 1120;
  static const double desktopMinHeight = 720;

  /// Şablon kategorileri öneri listesidir; kullanıcı yeni kategori
  /// girebilir. Kategoriler kod içinde iş kuralı olarak kullanılmaz.
  static const List<String> templateCategories = <String>[
    'BEP Geliştirme Birimi',
    'Öğretmenler Kurulu',
    'Zümre Öğretmenler Kurulu',
    'Şube Öğretmenler Kurulu',
    'Rehberlik ve Psikolojik Danışma',
    'Disiplin Kurulu',
    'Okul Yönetimi',
    'Genel',
  ];

  /// PDF/DOCX üretiminde kullanılabilecek yazı tipleri.
  static const List<String> fontFamilies = <String>[
    'Segoe UI',
    'Calibri',
    'Arial',
    'Times New Roman',
    'Cambria',
    'Georgia',
  ];

  static const List<String> pageSizes = <String>['A4', 'Letter'];
}
