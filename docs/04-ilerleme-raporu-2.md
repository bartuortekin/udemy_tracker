# 2. İlerleme Raporu ve Sunum İçeriği

**Proje:** Kurs Takip (Udemy Course Tracker) · **Hazırlayan:** Bartu Örtekin · **Tarih:** 8 Aralık 2026

## Rapor özeti

| Konu | Durum |
| --- | --- |
| SQLite şartı | ✅ Karşılandı: tüm veriler SQLite'ta, eski Hive verisi otomatik taşınıyor |
| Yeni özellikler | Ayarlar ekranı, günlük hatırlatma bildirimi, haftalık grafik, seri göstergesi, JSON yedek paylaşımı, kurs silme |
| Kalite | 50 otomatik test geçiyor, `flutter analyze` hatasız |
| Arayüz | Tamamen Türkçe, Material 3 teması, uygulama ikonu ve adı ("Kurs Takip") |
| Dokümanlar | Kapsam ve iş planı, organizasyon şeması, performans kaydı (`docs/`) |
| Halkla ilişkiler | Blog yazısı ve demo videosu taslağı hazır, yayın bekliyor |

## Bu dönemde karşılaşılan sorun

1 Kasım'daki son commit, iki dosyayı yanlışlıkla eski bir sürüme döndürmüştü. Bu yüzden Bugün ve İstatistik ekranlarına ulaşılamıyordu ve çalışma oturumları kaydedilmiyordu. Mevcut testler uygulamanın giriş noktasını kontrol etmediği için hatayı yakalayamadı.

**Çözüm:** Dosyalar düzeltildi ve uygulamayı başlatıp tüm sekmeleri açan bir widget testi (`test/app_shell_test.dart`) eklendi. Aynı hata bir daha olursa test başarısız olur.

---

## Sunum dosyaları

- Sunum: `docs/sunum/Kurs_Takip_2_Ilerleme_Sunumu.pptx` (PDF yedeği aynı klasörde). 12 slayt, her slaytta konuşmacı notları var.
- Rapor: `docs/sunum/Kurs_Takip_Proje_Raporu.docx` / `.pdf`
- Ekran görüntüleri: `docs/screenshots/`

Aşağıdaki metin taslak slayt içeriğidir; güncel ve son hâli PPTX dosyasındadır.

## Sunum slaytları (taslak)

### 1. Kapak
**Kurs Takip:** Çevrim içi kurslar için çalışma planlayıcı · 2. İlerleme Sunumu · Bartu Örtekin
*(Görsel: `docs/assets/app_icon.png`)*

### 2. Hatırlatma: Problem ve amaç
- Kurslar satın alınıyor ama yarıda kalıyor.
- Hangi kursa bugün ne kadar çalışmalıyım? Hedef tarihe yetişir miyim?
- **Kurs Takip:** günlük plan + zamanlayıcı + istatistik + hatırlatma

### 3. Ekip ve organizasyon
- Tek kişilik ekip, beş rol (yürütücü, geliştirme, veri, test, halkla ilişkiler)
- Performans kaydı ve iş planı `docs/` klasöründe, commit'lerle doğrulanabilir

### 4. 1. sunumdan bu yana yapılanlar
- ✅ SQLite'a geçiş (ödev şartı)
- ✅ Günlük hatırlatma bildirimi + Ayarlar ekranı
- ✅ 7 günlük çalışma grafiği, 🔥 seri göstergesi
- ✅ JSON yedek dışa aktarma (paylaş menüsü)
- ✅ Türkçe arayüz, tema, ikon
- ✅ Test sayısı 31 → 50

### 5. Mimari
```
Ekranlar → AppStore (Riverpod) → Repository'ler → SQLite
                   └→ ReminderScheduler → Yerel bildirim
```
- Her değişiklik önce SQLite'a yazılıyor, sonra arayüz güncelleniyor.
- Bildirim katmanı arayüzle soyutlandı, bu sayede testte sahte (fake) sürümü kullanılıyor.

### 6. Veritabanı
- Tablolar: `courses`, `study_sessions` (kurs silinince oturumları da silinir: `ON DELETE CASCADE`), `settings`
- İlerleme ve oturum **tek transaction'da** yazılıyor; ikisi birbiriyle çelişemez.
- Eski Hive verisi ilk açılışta bir kez taşınıyor. Taşıma testli: iki kez çalışmaz, silinmiş kursların oturumlarını atlar.

### 7. Planlayıcı algoritması
- Günlük ihtiyaç = kalan dakika ÷ hedefe kalan gün
- Kurslar aciliyete göre sıralanıyor; kapasite yetmezse ihtiyaçla orantılı bölünüyor.
- Önerilen süreyle tahmini bitiş tarihi hesaplanıyor → Önde / Planda / Geride / Süresi geçti

### 8. Canlı demo (2–3 dk)
`05-demo-senaryosu.md` dosyasındaki adımlarla gösterilecek.

### 9. Kalite ve test
- 50 test: planlayıcı, ilerleme hesabı, SQLite repository'leri, veri taşıma, hatırlatma, dışa aktarma, uygulama açılışı
- Testlerde SQLite bellek içinde çalışıyor (`sqflite_common_ffi`).
- `flutter analyze`: 0 sorun

### 10. Sonraki adımlar
- Gerçek cihazda kullanılabilirlik testi
- Blog yazısı ve YouTube demo videosunun yayını
- (Opsiyonel) Uzak sunucuya yedekleme, Google Play iç test sürümü
- Final raporu ve video
