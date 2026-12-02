# Tutanak Stüdyosu — Teknik Plan

> Genel amaçlı toplantı tutanağı ve dinamik belge şablonu oluşturma uygulaması.
> Windows öncelikli Flutter masaüstü uygulaması; mimari macOS ve Linux'a açıktır.

## 1. Ürün özeti

Uygulama iki bağımsız modülden oluşur:

1. **Şablon stüdyosu:** Kullanıcı A4 sayfa üzerinde bloklar ekleyerek kendi belge
   şablonunu oluşturur. Bloklar; başlık, paragraf, tablo, liste, karar, dinamik
   alan, tekrarlanabilir bölüm, koşullu içerik, sayfa sonu, boşluk ve ayraçtır.
2. **Belge üretimi:** Kullanıcı bir şablon seçer, şablonun tanımladığı dinamik
   alanları doldurur, toplantı verilerini girer ve A4 önizlemede son
   düzenlemeleri yapar. Sonuç DOCX veya PDF olarak dışa aktarılır.

BEP, öğretmenler kurulu, zümre, şube, rehberlik, disiplin gibi türler kodda özel
olarak ele alınmaz. Bunlar yalnızca kullanıcı şablonları için önerilen
kategorilerdir. Şablon içeriği her zaman veritabanında saklanır.

### Temel ilkeler

- Kod bilgisi gerektirmeyen şablon tasarımı.
- Şablon ile üretilen belgenin birbirinden bağımsız olması.
- Tüm verilerin yerel SQLite dosyasında tutulması; ağ servisi kullanılmaması.
- Şablon değişikliğinin geçmiş belgeleri değiştirmemesi.
- Blok ve alan modelinin yeni belge türlerine açık olması.
- Windows'ta gerçekten çalıştığı doğrulanmamış paketlerin kullanılmaması.

## 2. Teknik mimari

### 2.1 Katmanlar

```
UI (screens/widgets)
  ↓ Provider / ChangeNotifier controller
Application services (compose, validate, export)
  ↓
Repositories (SQL, dosya sistemi)
  ↓
SQLite (sqflite_common_ffi) / yerel dosyalar
```

- **Sunum katmanı:** Ekranlar, yeniden kullanılabilir widget'lar, controller'lar.
  Ekranlarda SQL veya doğrudan dosya işlemi bulunmaz.
- **Uygulama katmanı:** Şablon doğrulama, belge birleştirme, koşul değerlendirme,
  DOCX/PDF üretimi, yedekleme.
- **Veri katmanı:** Repository'ler; SQLite sorguları, transaction'lar, JSON
  eşleme.
- **Çekirdek:** Veritabanı açılışı/migration, tema, sabitler, yollar, tarih ve
  kimlik yardımcıları.

### 2.2 Özellik bazlı klasör yapısı (uygulanan)

```
lib/
  main.dart
  app.dart
  core/
    constants/
    database/          # AppDatabase, şema, migration
    services/          # yollar, yedekleme, pencere, klasör açma
    theme/
    utils/
  features/
    dashboard/
      data/ domain/ presentation/
    navigation/
      domain/ presentation/
    meetings/
    documents/
    templates/
    settings/
      data/ domain/ presentation/
  shared/
    models/
    widgets/
```

İlerleyen aşamalarda eklenecek modüller:

```
features/template_editor/
features/document_editor/
features/document_export/
features/meetings/  (veri girişi, katılımcı, gündem, karar)
```

### 2.3 Durum yönetimi

**Provider** seçildi; tüm projede tutarlı biçimde `ChangeNotifier` +
`context.watch/read` kullanılır. Riverpod'un kod üretimi ve ek karmaşıklığı bu
ölçekte gereksizdir. Controller'lar repository'lere constructor üzerinden bağlıdır;
global service locator yoktur. Bu yapı testte sahte repository enjeksiyonunu
kolaylaştırır.

### 2.4 Bağımlılık yönü

`presentation → application/domain → data` yönündedir. Ters bağımlılık yoktur.
Şablon düzenleyici, belge üreticisini bilmez; belge üreticisi yalnızca şablonun
JSON modelini ve toplantı verisini bilir.

## 3. Paketler ve gerekçeler

### 3.1 Aşama 1'de eklenen paketler

| Paket | Sürüm | Neden |
|---|---|---|
| `provider` | ^6.1.5 | Sade, yaygın, masaüstünde ek yapılandırma gerektirmeyen durum yönetimi. |
| `sqflite_common_ffi` | ^2.4.0 | Flutter masaüstünde SQLite; Windows/macOS/Linux'ta aynı API. |
| `sqflite_common` | ^2.5.8 | `Database`, `Batch`, `ConflictAlgorithm` tipleri için doğrudan bağımlılık. |
| `sqlite3` (dolaylı) | 3.5.2 | SQLite motoru. v3, native assets ile derlenir; `sqlite3_flutter_libs` artık gereksiz ve EOL. |
| `path` | ^1.9.1 | Platforma uygun dosya yolu birleştirme. |
| `path_provider` | ^2.1.6 | Windows uygulama verisi ve Belgeler klasörü. |
| `uuid` | ^4.6.0 | Şablon, toplantı, belge ve blok kimlikleri. |
| `intl` | 0.20.2 | Türkçe tarih/saat biçimlendirme. Flutter SDK sürümüne sabitlendi. |
| `window_manager` | ^0.5.2 | Minimum pencere boyutu, başlık, ortalanmış/maksimize pencere. |
| `file_selector` | ^1.1.0 | Windows destekli resmî klasör seçici (dışa aktarma klasörü). |
| `flutter_localizations` | SDK | Türkçe Material/Cupertino metinleri. |

### 3.2 İlerleyen aşamalarda eklenecek adaylar

| Paket | Aşama | Neden / koşul |
|---|---|---|
| `archive` | 7 | DOCX paketini ZIP olarak üretmek. Saf Dart, Windows'ta ek native bağımlılık yok. |
| `xml` | 7 | OOXML ve güvenli XML kaçışı. Saf Dart. |
| `pdf` | 7 | Saf Dart PDF üretimi. Türkçe için gömülü TTF gerekir. |
| `printing` | 7 (opsiyonel) | Uygulama içi PDF önizleme/yazdırma. PDFium native bağımlılığı ayrıca test edilmeden eklenmeyecek. |

`docx_template` gibi hazır şablon doldurma paketleri yerine kendi OOXML
üreticimiz tercih edilir; çünkü blok tabanlı, dinamik tablo ve sayfa sonu üreten
bir motorun hazır `.docx` şablonuna bağımlı olması esnekliği azaltır.

## 4. Veritabanı tasarımı

SQLite, `PRAGMA user_version` tabanlı migration sistemiyle açılır. Şema sürümü
`1`'dir. Tüm zamanlar UTC ISO-8601 metni, kimlikler UUID metni, boolean'lar
`0/1` olarak saklanır. Foreign key'ler her bağlantıda açılır.

### 4.1 Tablolar

**templates**

| Alan | Tip | Not |
|---|---|---|
| id | TEXT PK | UUID |
| name | TEXT | |
| description | TEXT | |
| category | TEXT | Öneri listesinden veya serbest metin |
| content_json | TEXT | Sayfa ayarları + alanlar + bloklar |
| version | INTEGER | Her kaydetmede artar |
| is_active | INTEGER | 0/1 |
| created_at, updated_at | TEXT | UTC ISO-8601 |

**template_fields** — JSON içindeki alan tanımlarının sorgulanabilir kopyası.
`UNIQUE(template_id, field_key)`, `ON DELETE CASCADE`. Alanların tek doğruluk
kaynağı `content_json`'dır; tablo raporlama/ilişki için senkron tutulur.

**meetings** — `template_id` nullable, `ON DELETE SET NULL`; böylece şablon
silinse bile toplantı korunur. Şablon sürümü ve türü anlık kopya olarak tutulur.

**meeting_field_values** — Şablondan gelen dinamik alan değerleri
(`meeting_id`, `field_key`, `value_json`). Sabit alan listesi kodlanmaz.

**meeting_participants** — ad, unvan, katılım durumu (`attended` / `absent`),
sıra, ileride kişi/öğrenci modülüne bağlanacak `person_ref`.

**agenda_items** — başlık, açıklama, sıra.

**participant_opinions** — gündem maddesi + katılımcı + görüş metni. Katılımcı
silinirse görüş korunur (`participant_id SET NULL`).

**decisions** — gündem maddesi, karar metni, karar numarası, sıra.

**documents** — üretilen belgenin bağımsız kopyası:
`content_snapshot` (çözümlenmiş bloklar), `data_snapshot` (kullanılan alan ve
koleksiyon verileri), `template_snapshot` (üretim anındaki şablon JSON'u),
`template_version`, `template_name`, `category`, durum. `template_id` ve
`meeting_id` silinirse `SET NULL` olur; belge asla cascade ile silinmez.

**app_settings** — anahtar/değer. Yeni ayar eklendiğinde eski kayıtlar bozulmaz;
eksik anahtarlar varsayılanla tamamlanır.

### 4.2 İndeksler

Şablon güncelleme/aktiflik, toplantı tarihi, katılımcı/gündem/görüş/karar
ilişkileri, belge güncelleme/durum/ilişkileri indekslenir.

### 4.3 Veri güvenliği

- Yedekler `VACUUM INTO` ile alınır; açık veritabanı dosyasını kopyalamak yerine
  tutarlı bir anlık görüntü üretilir. WAL içeriği de yedeğe dahildir.
- Günlük otomatik yedek, en fazla 10 dosya; manuel yedek de alınabilir.
- Şablon silme: alanlar cascade, toplantı/belge ilişkileri `SET NULL`.
- Toplantı silme: katılımcı/gündem/görüş/karar cascade; belgeler korunur.
- Belge içeriği her zaman snapshot olarak saklanır; şablon sonradan değişse de
  belge değişmez.
- Migration öncesi yedekleme ve downgrade koruması ilerleyen aşamalarda
  genişletilecek.

## 5. Şablon ve blok veri modeli

Kök JSON:

```json
{
  "schemaVersion": 1,
  "page": {},
  "fields": [],
  "blocks": []
}
```

- `schemaVersion`: İleri uyumluluk için. Bilinmeyen blok tipleri okunurken
  kaybolmaz, `unknown` olarak korunur.
- `page`: Sayfa boyutu, yön, kenar boşlukları, varsayılan metin stili, alt bilgi.
- `fields`: Dinamik alan kayıtları. Anahtar benzersiz ve rezerve adlarla
  çakışamaz.
- `blocks`: Sıralı blok listesi. Her blokta `id`, `type` ve tipe özgü alanlar.

### 5.1 Blok tipleri

| Tip | Temel alanlar |
|---|---|
| `heading` | `text`, `style` (boyut, kalın, hizalama, renk) |
| `paragraph` | `text` (satır içi `{{ALAN}}` token'ları), `style` (kalın, italik, altı çizili, boyut, hizalama, satır aralığı) |
| `field` | `fieldKey`, `style` — alanı ayrı blok olarak gösterir |
| `table` | `columnWidths`, `rows` (hücre metinleri), `headerRow`, `border`, `align` |
| `list` | `ordered`, `items` |
| `decisions` | `items[{number,text}]`, `numbering: auto/manual`, `prefix` |
| `repeatable` | `source` (`participants`, `agendaItems`, `decisions`, `item.opinions`...), `itemTemplate` (blok listesi), `emptyText` |
| `conditional` | `condition {left, operator, right}`, `then[]`, `else[]` |
| `pageBreak` | — |
| `spacer` | `heightMm` |
| `divider` | `thickness`, `color` |

### 5.2 Dinamik alan türleri

`shortText`, `longText`, `date`, `time`, `number`, `select`, `multiSelect`,
`boolean`, `person`, `student`, `autoText`.

Alan tanımı:

```json
{
  "key": "TOPLANTI_TARIHI",
  "label": "Toplantı Tarihi",
  "type": "date",
  "required": true,
  "defaultValue": null,
  "description": "Tutanağın düzenlendiği tarih",
  "options": [],
  "config": { "format": "dd.MM.yyyy" }
}
```

- `person` / `student`: İlk sürümde metin + katılımcı önerisi; ileride kişi
  dizini ve öğrenci modülüne bağlanacak şekilde `person_ref` alanı ayrıldı.
- `autoText`: `config.template` içindeki diğer alanlardan türetilir; örneğin
  `"{{BASKAN_ADI}} başkanlığında"`.
- Anahtarlar Türkçe karakterlerden arındırılmış `UPPER_SNAKE_CASE` olarak
  üretilir. Rezerve önekler: `fields.`, `participants.`, `agenda.`, `decisions.`,
  `document.`, `item.`.

### 5.3 Metin içi alan kullanımı

Paragraf ve tablo hücrelerinde `{{TOPLANTI_TARIHI}}` biçimi kullanılır.
Düzenleyicide bu token'lar **chip** olarak gösterilir; ham metin düzenlenirken
araç çubuğundan alan eklenir. Belge üretiminde token gerçek değerle değiştirilir.
Çözümlenemeyen zorunlu alan üretimi durdurur; isteğe bağlı alan boş bırakılır.

### 5.4 Sistem değişkenleri

- `participants.all`, `participants.attendedCount`, `participants.absentCount`,
  `participants.absentNames`, `participants.attendedNames`
- `agenda.count`
- `decisions.all`, `decisions.count`
- `document.generatedAt`, `document.title`

### 5.5 Örnek BEP şablonu

Tam örnek: [`docs/ornek_bep_sablonu.json`](ornek_bep_sablonu.json)

## 6. Şablon düzenleyici nasıl çalışacak?

### 6.1 Ekran düzeni

- **Sol panel:** Blok paleti ve şablon alanları listesi.
- **Orta alan:** Gerçek A4 oranında, mm tabanlı sayfa. Bloklar sayfa akışında
  sıralanır; seçili blok vurgulanır.
- **Sağ panel:** Seçili bloğun özellikleri (metin, hizalama, yazı tipi, tablo
  satır/sütun, alan anahtarı vb.).
- **Üst çubuk:** Geri al, yinele, kaydet, önizleme, sayfa ayarları, DOCX/PDF.

### 6.2 Düzenleme modeli

- Bloklar `List<Block>` olarak tutulur; sıralama `ReorderableListView` ve
  sürükleme tutamaçlarıyla yapılır.
- Her işlem (ekle, sil, taşı, özellik değiştir) geri al/yinele yığınına komut
  olarak yazılır. Metin girişleri 400 ms debounce ile tek komuta indirgenir.
- Blok ekleme, seçili bloğun altına yapılır; sayfa sonu ve boşluk blokları
  önizlemede görünür.
- Kaydetme: şablon JSON'u doğrulanır, alan anahtarları benzersizleştirilir,
  `template_fields` transaction içinde yeniden senkronlanır, sürüm artırılır.
- Kapanmadan önce kaydedilmemiş değişiklik varsa onay istenir; otomatik taslak
  kaydı ilerleyen aşamada eklenir.

### 6.3 Önizleme

Şablon önizlemesi örnek/boş değerlerle çalışır. Dinamik alanlar chip olarak
gösterilir. Belge önizlemesi ise gerçek toplantı verisiyle çözümlenmiş snapshot
üzerinden A4 sayfalar üretir. İkisi aynı blok renderer'ını kullanır; böylece
düzenleyici ile çıktı arasındaki fark azalır.

### 6.4 Sayfa kırılması

Renderer, mm cinsinden içerik yüksekliğini takip eder. Sayfa sonu blokları zorunlu
kırılma; tablo satırları ve paragraflar ise ölçülen yüksekliğe göre otomatik
kırılma üretir. DOCX ve PDF motorları aynı `LayoutMetrics` modelini kullanır.
Word'ün kendi akış motoru birebir taklit edilemez; bu nedenle hedef "aynı içerik,
aynı sayfa ayarları, makul görsel yakınlık"tır.

## 7. Belge oluşturma akışı

1. Kullanıcı aktif bir şablon seçer.
2. Şablonun `fields` tanımından dinamik form üretilir.
3. Toplantı bilgileri, katılımcılar, gündem, görüşler ve kararlar girilir.
4. `TemplateComposer`:
   - alan değerlerini doğrular,
   - `{{TOKEN}}` metinlerini çözer,
   - koşulları değerlendirir,
   - tekrarlanabilir bölümleri koleksiyonlardan üretir,
   - karar numaralarını sıralar,
   - sayfa kırılmalarını hesaplar.
5. Sonuç `ResolvedDocument` olarak A4 önizlemede gösterilir.
6. Kullanıcı yalnızca bu belgeyi etkileyen son düzenlemeleri yapar.
7. Belge; `content_snapshot`, `data_snapshot` ve `template_snapshot` ile
   kaydedilir. Şablonun sonraki sürümleri bu belgeyi değiştirmez.
8. DOCX/PDF üretimi snapshot üzerinden yapılır; şablon tekrar okunmaz.

## 8. Word ve PDF üretimi

### 8.1 DOCX

Kendi OOXML üreticisi:

- `[Content_Types].xml`, `_rels/.rels`, `word/document.xml`,
  `word/styles.xml`, `word/numbering.xml`, `word/settings.xml`,
  `word/fontTable.xml`, `word/header*.xml`, `word/footer*.xml`,
  `docProps/core.xml`, `docProps/app.xml`.
- A4: 11906 × 16838 twip; kenar boşlukları mm → twip.
- Paragraf: `w:pPr` (hizalama, aralık, `keepNext`), `w:rPr` (font, yarım punto
  boyut, kalın/italik/altı çizili, renk).
- Tablolar: `w:tbl`, `w:tblPr`, `w:tblGrid`, `w:tc`, kenarlık ve hücre
  boşlukları; başlık satırı `tblHeader` ile tekrarlanır.
- Sayfa sonu: `w:br w:type="page"` veya paragraf `pageBreakBefore`.
- Sayfa numarası: footer içinde `PAGE` / `NUMPAGES` alanları.
- Türkçe: DOCX zaten Unicode'dur; XML kaçışı ve UTF-8 kodlaması yeterlidir.
- Paket `archive` ile ZIP'lenir; dosya adı sanitize edilir.

Doğrulama: XML iyi biçimli mi, `[Content_Types]` tüm parçaları kapsıyor mu,
Word/LibreOffice açıyor mu, tablo ve sayfa sonu korunuyor mu? Otomatik testte
`python-docx` veya OOXML şema doğrulaması kullanılacak.

### 8.2 PDF

- `pdf` paketi (saf Dart, Windows'ta native bağımlılık yok).
- Türkçe için gömülü TTF zorunlu. Plan: OFL lisanslı **Noto Sans** (normal/kalın/
  italik) varlıklarını pakete eklemek. Lisans dosyası dağıtıma dahil edilir.
- Sayfa: A4 (595.28 × 841.89 pt), mm → pt dönüşümü.
- `MultiPage` + `Theme` + `Widget` tabanlı akış; tablolar `Table` widget'ı veya
  özel satır çizimi. Sayfa numarası footer'da.
- Uzun tablolar sayfa taşarsa başlık satırı tekrarlanır; satır bölünmesi
  desteklenir.
- PDF içi metin seçilebilir olur (gömülü font ile).

### 8.3 Ortaklık ve farklar

- Aynı `ResolvedDocument` modeli ve aynı mm tabanlı ölçüler kullanılır.
- Word kendi satır sonu/kerning motorunu kullandığı için piksel eşitliği
  garanti edilemez. Hedef: aynı sayfa boyutu, kenar boşluğu, içerik sırası,
  tablo yapısı, sayfa sonları ve okunabilirlik.
- Testlerde Türkçe karakter, uzun paragraf, çok sayfalı tablo, imza bloğu ve
  sayfa numarası senaryoları ayrı ayrı doğrulanır.

## 9. Aşamalar ve tamamlanma kriterleri

### Aşama 1 — Proje temeli ✅ (bu teslim)

- Flutter Windows/macOS/Linux projesi.
- Provider tabanlı mimari, tema, ortak bileşenler.
- SQLite bağlantısı, şema v1, migration altyapısı, foreign key'ler.
- Ana ekran, sol navigasyon, altı hedef ekran.
- Ayarlar ekranı (sayfa, tipografi, dışa aktarma klasörü, yedekleme).
- Günlük otomatik yedek + manuel yedek.
- Testler ve Windows derlemesi.

**Kabul kriteri:** `flutter analyze` temiz, testler geçiyor, Windows debug
derlemesi açılıyor, veritabanı ilk açılışta oluşuyor, navigasyon çalışıyor,
ayarlar kalıcı, yedek dosyası açılabiliyor.

### Aşama 2 — Şablon yönetimi

- Şablon listeleme, arama, kategori filtresi.
- Oluşturma, düzenleme, kopyalama, silme, aktif/pasif.
- Sürüm artırma, `template_fields` senkronizasyonu.
- Silmede belgelerin korunması.

**Kabul:** CRUD ve kopyalama çalışıyor; şablon silindiğinde ilişkili belge
açılabiliyor; aynı isimli şablonlar çakışmıyor; boş/geçersiz içerik kaydedilmiyor.

### Aşama 3 — Blok tabanlı düzenleyici

- A4 çalışma alanı, üç panel, blok paleti, özellik paneli.
- Başlık, paragraf, tablo, liste; ardından karar, boşluk, ayraç, sayfa sonu.
- Ekleme, silme, kopyalama, yukarı/aşağı taşıma, sürükle-bırak.
- Geri al/yinele, kaydetme, yeniden açma, sayfa ayarları.

**Kabul:** 50 bloklu şablon kaydedilip aynen açılıyor; sürükle-bırak sıralama
kalıcı; geri al/yinele tutarlı; uygulama yeniden başlatıldığında veri kaybı yok.

### Aşama 4 — Dinamik alanlar

- 11 alan türü, benzersiz anahtar doğrulaması, varsayılan/yardım metni.
- Metin içinde chip olarak alan ekleme; tablo hücresinde kullanım.
- Koşullu içerik ve tekrarlanabilir bölümler.
- Örnek değerlerle şablon önizlemesi.

**Kabul:** Aynı anahtar iki kez tanımlanamıyor; alan silinince referanslar
uyarıyor; koşul doğru dalı üretiyor; katılımcı listesi tekrarında doğru sayıda
satır oluşuyor.

### Aşama 5 — Toplantı oluşturma

- Aktif şablon seçimi, dinamik form.
- Katılımcı, gündem, görüş, karar yönetimi; sıralama.
- Taslak kaydetme ve devam etme.
- Alan doğrulama, zorunlu alan kontrolü.

**Kabul:** Yarım toplantı taslağı yeniden açılıyor; katılımcı silindiğinde
görüşü korunuyor; karar numaraları benzersiz ve sıralı; şablon alanları
değiştiğinde eski toplantı verisi bozulmuyor.

### Aşama 6 — Belge oluşturma ve önizleme

- Şablon + toplantı birleştirme.
- Token, koşul, tekrar, karar numarası çözümü.
- A4 önizleme, sayfa numaraları, imza bölümü.
- Belge üzerinde son düzenleme; snapshot kaydı.

**Kabul:** Aynı şablondan iki farklı belge bağımsız; şablon güncellenince eski
belge değişmiyor; zorunlu alan boşsa anlaşılır hata; 30+ sayfa önizleme akıcı.

### Aşama 7 — DOCX / PDF

- DOCX üretimi, A4, tablo, sayfa sonu, footer sayfa numarası.
- PDF üretimi, gömülü Türkçe font, sayfa numarası.
- Dışa aktarma klasörü, dosya adı çakışma yönetimi.
- Uzun belge ve Türkçe karakter testleri.

**Kabul:** `ğüşİıöçĞÜŞİÖÇ` her iki çıktıda doğru; DOCX Word/LibreOffice'te
açılıyor; tablo ve sayfa sonları korunuyor; PDF metni seçilebiliyor; 100 sayfalık
belge makul sürede üretiliyor.

### Aşama 8 — Son kontroller

- Hata/veri kaybı testleri, migration testi, geri yükleme.
- Büyük veri ve bellek testleri.
- Windows release derlemesi, imzalama/dağıtım notları.
- Kullanıcı dokümantasyonu.

**Kabul:** Release exe temiz makinede açılıyor; yedekten geri dönüş çalışıyor;
test kapsamı kritik akışları kapsıyor; bilinen veri kaybı senaryosu yok.

## 10. Teknik riskler ve azaltma planı

### 10.1 Word / DOCX

| Risk | Etki | Azaltma |
|---|---|---|
| OOXML'in eksik/hatalı üretilmesi | Word dosyayı açmaz | Parça parça şema testi, `python-docx` ile açma, Word/LibreOffice ile görsel kontrol |
| Sayfa sonu ve tablo taşması farkı | Word'de farklı sayfalama | Ortak mm ölçü modeli, `keepNext`, `tblHeader`, test belgeleri |
| Yazı tipi hedef makinede yok | Görünüm kayması | Word'de yaygın font adları; PDF'te gömülü font; fallback |
| Türkçe karakter | Bozuk metin | UTF-8, XML kaçışı, birim testi |
| Sayfa numarası alanları | Yanlış numara | Footer `PAGE/NUMPAGES`, Word'de alan güncelleme testi |
| ZIP/Content Types hatası | "Onarılacak dosya" uyarısı | Tüm parçaları kapsayan content types, sıkı test |

### 10.2 PDF

| Risk | Etki | Azaltma |
|---|---|---|
| Yerleşik fontlarda Türkçe glif yok | `?` karakterler | Noto Sans TTF gömme, lisans dosyası, karakter testi |
| Uzun tablo taşması | İçerik kaybı | Sayfa kırma algoritması, satır bazlı bölme, test |
| Word ile görsel fark | Tutarsız çıktı | Ortak ölçü modeli; piksel eşitliği hedefi değil, yapısal eşitlik |
| PDF motoru performansı | Yavaş dışa aktarma | Snapshot üzerinden üretim, ileride isolate |
| `printing`/PDFium native sorunu | Önizleme çalışmaz | İlk sürümde PDF önizlemesi Flutter A4 renderer ile; `printing` opsiyonel ve ayrı test |

### 10.3 Diğer

| Risk | Azaltma |
|---|---|
| Windows'ta SQLite DLL/native assets | `sqflite_common_ffi` + sqlite3 v3 native assets; derleme ve testte doğrulandı |
| Türkçe/boşluklu proje yolu | `File` API'leri, UTF-8, yol kaçışı; dışa aktarma adı sanitize |
| Uzun belgelerde UI performansı | `ListView.builder`, blok bazlı rebuild, snapshot, ölçüm testi |
| Geri al/yinele belleği | Komut bazlı yığın, sınırlı geçmiş, metin debounce |
| Sürükle-bırak çakışması | Ayrı tutamaç, `ReorderableListView`, test |
| Şablon silme veri kaybı | `SET NULL` + snapshot + onay |
| Migration hatası | `PRAGMA user_version`, sıralı migration, açılış öncesi yedek |
| Alan anahtarı yeniden adlandırma | Referans taraması, otomatik güncelleme veya uyarı |
| Türkçe büyük/küçük harf | `İ/ı` dönüşümü için özel fonksiyon; anahtar üretiminde ASCII |

## 11. Aşama 1 teslim durumu

### Oluşturulan başlıca dosyalar

- `lib/main.dart`, `lib/app.dart`
- `lib/core/database/app_database.dart`
- `lib/core/database/database_schema.dart`
- `lib/core/database/database_migrations.dart`
- `lib/core/services/app_paths.dart`
- `lib/core/services/backup_service.dart`
- `lib/core/services/desktop_window_service.dart`
- `lib/core/services/desktop_launcher.dart`
- `lib/core/theme/*`
- `lib/features/navigation/*`
- `lib/features/dashboard/*`
- `lib/features/settings/*`
- `lib/features/meetings/presentation/meetings_screen.dart`
- `lib/features/documents/presentation/documents_screen.dart`
- `lib/features/templates/presentation/*`
- `lib/shared/widgets/*`
- `test/core/database/app_database_test.dart`
- `test/core/services/backup_service_test.dart`
- `test/features/dashboard/dashboard_repository_test.dart`
- `test/widget_test.dart`

### Çalıştırma

```powershell
flutter pub get
flutter run -d windows
```

### Doğrulama

```powershell
flutter analyze
flutter test
flutter build windows
```

### Veri konumları

- Veritabanı: `%APPDATA%` altındaki uygulama destek klasöründe `data/tutanak.db`
- Yedekler: aynı kök altında `backups/`
- Varsayılan dışa aktarma: Belgeler/Tutanak Stüdyosu

## 12. Açık kararlar / sonraki adımlar

- Tablo hücresi birleştirme ilk sürümde yok; model buna hazır (`colSpan/rowSpan`
  ileride eklenebilir).
- Şablon içi gerçek zengin metin (kelime bazlı kalın/italik) yerine blok bazlı
  stil + satır içi alan chip'i kullanılacak. Bu, veri modelini ve çıktı
  güvenilirliğini sade tutar.
- `person` ve `student` alanları ilk sürümde metin/öneri; ileride kişi ve
  öğrenci modülleri eklendiğinde `person_ref` ile ilişkilendirilecek.
- Yazdırma ve uygulama içi PDF önizleme, `printing` bağımlılığı Windows'ta
  doğrulandıktan sonra değerlendirilecek.
