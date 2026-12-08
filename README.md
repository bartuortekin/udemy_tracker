<p align="center"><img src="docs/assets/app_icon.png" width="120" alt="Kurs Takip ikonu"></p>

# Kurs Takip (Udemy Course Tracker)

Flutter ile geliştirilen, çevrim içi kurslar için kişisel çalışma planlayıcı ve ilerleme takip uygulaması.

**2026–2027 Güz Dönemi, Mobil Programlama Dersi Projesi**
**Geliştirici ve proje yürütücüsü:** Bartu Örtekin

## Amaç

Kullanıcının takip ettiği kursları, günlük çalışma kapasitesini ve hedef bitiş tarihlerini tek uygulamada birleştirmek. Uygulama her gün için otomatik bir çalışma planı oluşturur, oturumları kaydeder, ilerlemeyi grafiklerle gösterir ve günlük hatırlatma gönderir.

## Özellikler

- **Günlük planlayıcı:** Günlük kapasite kurslar arasında aciliyete göre dağıtılır. Tahmini bitiş tarihi ve "Önde / Planda / Geride / Süresi geçti" durumu gösterilir.
- **Kurs yönetimi:** Ekleme, düzenleme, silme (kursun oturumlarıyla birlikte)
- **Çalışma oturumu:** Zamanlayıcı (arka plana atılınca da doğru sayar) ve hızlı "+30 dk"
- **İstatistikler:** Toplam süre, bugün, son 7 gün, 🔥 çalışma serisi, en çok çalışılan kurs, 7 günlük çubuk grafik
- **Günlük hatırlatma bildirimi:** Saat seçimi, test bildirimi
- **Veri dışa aktarma:** Tüm veriler JSON yedeği olarak paylaş menüsüyle gönderilebilir.
- **SQLite ile yerel saklama:** Eski sürümün Hive verileri otomatik taşınır.
- Türkçe arayüz, açık/koyu tema

## Ekranlar

<p align="center">
  <img src="docs/screenshots/01_bugun.png" width="200" alt="Bugün">
  <img src="docs/screenshots/02_kurslar.png" width="200" alt="Kurslar">
  <img src="docs/screenshots/06_istatistik_grafik.png" width="200" alt="İstatistik">
  <img src="docs/screenshots/07_ayarlar.png" width="200" alt="Ayarlar">
</p>

| Sekme / ekran | Açıklama |
| --- | --- |
| Bugün | Günlük ilerleme, seri, bugünün planı, günlük süre ayarı |
| Kurslar | Kurs listesi, ilerleme, çalış / +30 dk / düzenle |
| Kurs ekle / düzenle | Kurs bilgileri, hedef tarih, silme |
| Çalışma oturumu | Zamanlayıcı |
| İstatistik | Özet kartlar, 7 günlük grafik, kurs ilerlemeleri |
| Ayarlar | Günlük süre, hatırlatma, test bildirimi, dışa aktarma, sürüm |

## Mimari

```
Ekranlar ──ref.watch──▶ AppStore (Riverpod) ──▶ Repository'ler ──▶ SQLite
                              └──▶ ReminderScheduler ──▶ Yerel bildirim
```

| Klasör | İçerik |
| --- | --- |
| `lib/core/database` | SQLite şeması (`AppDatabase`), Hive → SQLite taşıma |
| `lib/core/state` | `AppStore`: arayüzün tek veri kaynağı |
| `lib/core/notifications` | Günlük hatırlatma zamanlayıcısı |
| `lib/core/settings` | Günlük kapasite ve hatırlatma ayarları |
| `lib/core/export` | JSON yedeği |
| `lib/features/*` | Özellik bazlı ekranlar, modeller ve iş kuralları |

## Kullanılan Teknolojiler

| Alan | Paket |
| --- | --- |
| Arayüz | Flutter (Material 3), `flutter_localizations` |
| Durum yönetimi | `flutter_riverpod` |
| Veritabanı | `sqflite` (SQLite) |
| Bildirim | `flutter_local_notifications`, `timezone`, `flutter_timezone` |
| Grafik | `fl_chart` |
| Paylaşım | `share_plus`, `path_provider` |
| Eski veri taşıma | `hive`, `hive_flutter` |
| Test | `flutter_test`, `sqflite_common_ffi` |

Öncelikli hedef platform Android'dir.

## Veri Saklama

Uygulama verileri cihazda **SQLite** veritabanında (`udemy_tracker.db`) saklanır:

| Tablo | İçerik |
| --- | --- |
| `courses` | Kurs bilgileri, ilerleme, hedef tarih |
| `study_sessions` | Her çalışma oturumu (`course_id` → `courses.id`, `ON DELETE CASCADE`) |
| `settings` | Günlük süre, hatırlatma ayarları gibi anahtar–değer çiftleri |

- İlerleme kaydı ve oturum ekleme tek bir SQLite transaction'ında yapılır.
- İlk prototip Hive kullanıyordu. Uygulama ilk açılışta eski Hive verilerini bir kez SQLite'a aktarır (`LegacyHiveMigration`).

Udemy hesabına giriş gerekmez. Kurs bilgileri kullanıcı tarafından girilir.

## Kurulum ve Çalıştırma

Flutter SDK ve Android geliştirme ortamı gereklidir.

```bash
flutter pub get
flutter run            # bağlı cihaz veya emülatörde
flutter analyze        # statik analiz
flutter test           # 50 otomatik test
flutter build apk --release
```

APK çıktısı: `build/app/outputs/flutter-apk/app-release.apk`

## Proje Dokümanları

| Doküman | İçerik |
| --- | --- |
| [Kapsam ve iş planı](docs/01-proje-kapsam-ve-is-plani.md) | Problem, amaç, kapsam, mimari, veri modeli, iş planı, riskler |
| [Organizasyon şeması](docs/02-organizasyon-semasi.md) | Roller ve sorumluluklar |
| [Performans kaydı](docs/03-performans-kaydi.md) | İş kalemleri, durum ve kanıt (commit) |
| [2. ilerleme raporu](docs/04-ilerleme-raporu-2.md) | Rapor ve sunum slayt içeriği |
| [Demo senaryosu](docs/05-demo-senaryosu.md) | Canlı demo adımları, olası sorular |
| [Tanıtım](docs/06-tanitim-blog-ve-video.md) | Blog yazısı, video senaryosu |
| [Sunum (PPTX)](docs/sunum/Kurs_Takip_2_Ilerleme_Sunumu.pptx) · [PDF](docs/sunum/Kurs_Takip_2_Ilerleme_Sunumu.pdf) | 2. ilerleme sunumu, 12 slayt, konuşmacı notlarıyla |
| [Rapor (DOCX)](docs/sunum/Kurs_Takip_Proje_Raporu.docx) · [PDF](docs/sunum/Kurs_Takip_Proje_Raporu.pdf) | Proje dokümanı ve 2. ilerleme raporu |
| [Ekran görüntüleri](docs/screenshots/) | Android emülatöründen 11 ekran |

## Proje Organizasyonu

Proje tek kişilik ekip tarafından yürütülmektedir. Proje yönetimi, mobil geliştirme, veri yönetimi, test ve halkla ilişkiler rollerinin hepsi Bartu Örtekin'dedir. Ayrıntılar: [organizasyon şeması](docs/02-organizasyon-semasi.md).

## Kapsam

Bu uygulama bağımsız bir kişisel takip aracıdır; Udemy ile resmi bir bağlantısı yoktur. Udemy API entegrasyonu, otomatik video izleme takibi, ödeme sistemi ve bulut senkronizasyonu kapsam dışındadır.
