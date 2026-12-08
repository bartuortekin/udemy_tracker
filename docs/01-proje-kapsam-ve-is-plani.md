# Kurs Takip (Udemy Course Tracker): Proje Başlığı, Kapsam ve İş Planı

**Ders:** Mobil Programlama, 2026–2027 Güz Dönemi
**Proje yürütücüsü:** Bartu Örtekin
**Depo:** https://github.com/bartuortekin/udemy_tracker

## 1. Proje başlığı

**Kurs Takip: Çevrim içi kurslar için kişisel çalışma planlayıcı ve ilerleme takip uygulaması**

## 2. Problem

Çevrim içi kurs platformlarından (Udemy vb.) çok sayıda kurs satın alınıyor, ancak bunların büyük kısmı yarıda kalıyor. Kullanıcının:

- hangi kursa ne kadar süre ayırması gerektiğini,
- belirlediği tarihe kadar kursu bitirip bitiremeyeceğini,
- geçmişte ne kadar düzenli çalıştığını

görebileceği basit bir araç yok. Platformların kendi ekranları yalnızca "% tamamlandı" bilgisini gösteriyor.

## 3. Amaç

Kullanıcının takip ettiği kursları, günlük çalışma kapasitesini ve hedef bitiş tarihlerini tek uygulamada birleştirip:

1. her gün için **otomatik bir çalışma planı** oluşturmak,
2. çalışma oturumlarını **zamanlayıcıyla kaydetmek**,
3. ilerlemeyi **istatistik ve grafiklerle** göstermek,
4. **günlük hatırlatma bildirimiyle** düzenli çalışmayı desteklemek.

## 4. Kapsam

### Kapsam dahilinde

| Modül | Özellikler |
| --- | --- |
| Kurs yönetimi | Kurs ekleme, düzenleme, silme; toplam süre, bölüm sayısı, başlangıç ve hedef tarih |
| Günlük planlayıcı | Günlük kapasiteyi kurslar arasında dağıtma, tahmini bitiş tarihi, "önde / planda / geride / süresi geçti" durumu |
| Çalışma oturumu | Zamanlayıcı ile oturum, hızlı "+30 dk" ekleme, oturum geçmişi |
| İstatistikler | Toplam süre, bugün, son 7 gün, çalışma serisi, en çok çalışılan kurs, 7 günlük çubuk grafik |
| Hatırlatma | Kullanıcının seçtiği saatte günlük yerel bildirim, test bildirimi |
| Veri | SQLite ile yerel saklama, eski Hive verisinin otomatik taşınması, JSON yedeğini paylaşma |

### Kapsam dışında

- Udemy API entegrasyonu ve otomatik video izleme takibi (Udemy'nin herkese açık kişisel API'si yok)
- Ödeme sistemi
- Kullanıcı hesabı ve bulut senkronizasyonu (ileride geliştirilebilir, bkz. §8)

Uygulamanın Udemy ile resmi bir bağlantısı yoktur. Kurs bilgileri kullanıcı tarafından girilir.

## 5. Hedef kitle

Kendi kendine çevrim içi kurslarla öğrenen öğrenciler ve çalışanlar.

## 6. Teknik mimari

| Katman | Teknoloji |
| --- | --- |
| Arayüz | Flutter (Material 3), Türkçe yerelleştirme |
| Durum yönetimi | Riverpod (`ChangeNotifierProvider` + `AppStore`) |
| Veri saklama | **SQLite** (`sqflite`); `courses`, `study_sessions`, `settings` tabloları |
| Bildirim | `flutter_local_notifications` + `timezone` |
| Grafik | `fl_chart` |
| Paylaşım | `share_plus`, `path_provider` |
| Test | `flutter_test`, `sqflite_common_ffi` (bellek içi SQLite) |

```mermaid
flowchart LR
    UI[Ekranlar<br/>Bugün · Kurslar · İstatistik · Ayarlar]
    Store[AppStore<br/>Riverpod]
    Repo[Repository'ler<br/>Course · StudySession · Settings]
    DB[(SQLite<br/>udemy_tracker.db)]
    Notif[ReminderScheduler<br/>yerel bildirim]
    UI -- ref.watch --> Store
    Store --> Repo --> DB
    Store --> Notif
```

### Veri modeli

```mermaid
erDiagram
    courses ||--o{ study_sessions : "ON DELETE CASCADE"
    courses {
        TEXT id PK
        TEXT title
        INTEGER total_duration_minutes
        INTEGER total_sections
        TEXT start_date
        TEXT target_date
        INTEGER completed_minutes
        INTEGER streak
        TEXT last_study_date
    }
    study_sessions {
        TEXT id PK
        TEXT course_id FK
        TEXT started_at
        TEXT ended_at
        INTEGER duration_minutes
        TEXT source
    }
    settings {
        TEXT key PK
        TEXT value
    }
```

İlerleme güncellemesi ve oturum kaydı **tek transaction** içinde yazılır.

## 7. İş planı

Durum sütunu GitHub commit geçmişiyle doğrulanabilir.

| # | İş kalemi | Sorumlu | Durum |
| --- | --- | --- | --- |
| 1 | Konu seçimi, kapsam ve iş planı dokümanı | Bartu Örtekin | Tamamlandı |
| 2 | Ekip organizasyon şeması | Bartu Örtekin | Tamamlandı |
| 3 | GitHub deposu (public) | Bartu Örtekin | Tamamlandı |
| 4 | Kurs ekleme/listeleme, Hive ile ilk prototip | Bartu Örtekin | Tamamlandı (ilk prototip) |
| 5 | Günlük planlayıcı algoritması ve testleri | Bartu Örtekin | Tamamlandı |
| 6 | Çalışma oturumu, istatistik ve Bugün ekranları | Bartu Örtekin | Tamamlandı |
| 7 | SQLite veri katmanı, Hive'dan veri taşıma | Bartu Örtekin | Tamamlandı (8 Ara 2026) |
| 8 | Türkçe arayüz, tema, uygulama ikonu ve kimliği | Bartu Örtekin | Tamamlandı (8 Ara 2026) |
| 9 | Günlük hatırlatma bildirimi, ayarlar ekranı | Bartu Örtekin | Tamamlandı (8 Ara 2026) |
| 10 | Haftalık grafik, seri göstergesi, JSON dışa aktarma | Bartu Örtekin | Tamamlandı (8 Ara 2026) |
| 11 | Gerçek Android cihazda kullanılabilirlik testi | Bartu Örtekin | Planlandı |
| 12 | Tanıtım: blog yazısı ve YouTube demo videosu | Bartu Örtekin | Planlandı |
| 13 | Haftalık ilerleme raporları | Bartu Örtekin | Devam ediyor |
| 14 | (Opsiyonel) Uzak sunucu yedekleme | Bartu Örtekin | Değerlendiriliyor |
| 15 | (Opsiyonel) Google Play iç test yayını | Bartu Örtekin | Değerlendiriliyor |
| 16 | Final raporu ve final video sunumu | Bartu Örtekin | Planlandı |

## 8. Riskler ve önlemler

| Risk | Önlem |
| --- | --- |
| Tek kişilik ekipte iş yükü | Özellikler küçük, bağımsız commit'lere bölündü; otomatik testler regresyonları yakalıyor |
| Veri kaybı (depolama değişikliği) | Hive → SQLite taşıması tek seferlik, test edilmiş ve eski dosyalara dokunmuyor |
| Android bildirim kısıtlamaları | İzin yalnızca kullanıcı açınca isteniyor; ek izin gerektirmeyen zamanlama modu kullanılıyor |
| Udemy verisine otomatik erişim yok | Kapsam bilinçli olarak manuel girişle sınırlandı |
