# Tutanak Stüdyosu

Windows öncelikli, SQLite tabanlı toplantı tutanağı ve dinamik belge
şablonu uygulaması.

## Özellikler

- Şablon oluşturma, düzenleme, kopyalama, sürümleme ve aktif/pasif yönetimi
- A4 blok düzenleyici; başlık, paragraf, tablo, liste, karar, boşluk, ayraç ve sayfa sonu
- Satır içi `{{ALAN_ANAHTARI}}` dinamik alanları
- Katılımcı, gündem, görüş ve karar yönetimi
- Toplantı verilerinden bağımsız belge snapshot'ları
- DOCX ve PDF dışa aktarma
- Türkçe Noto Sans PDF fontu
- Yerel SQLite yedeği ve otomatik yedekleme

## Geliştirme

```powershell
flutter pub get
flutter analyze
flutter test
flutter run -d windows
```

## Windows release

```powershell
flutter build windows
```

Üretilen uygulama:
`build\windows\x64\runner\Release\tutanak_studyosu.exe`
