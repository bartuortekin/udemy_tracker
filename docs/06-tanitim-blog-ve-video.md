# Halkla İlişkiler: Blog Yazısı Taslağı ve Video Senaryosu

Yayınladıktan sonra bağlantıları `03-performans-kaydi.md` dosyasına ve haftalık rapora ekle.
Önerilen yerler: Medium veya dev.to (blog), YouTube "liste dışı" ya da herkese açık (video), LinkedIn gönderisi.

---

## Blog yazısı (taslak)

### Yarım kalan Udemy kurslarım için bir planlayıcı yazdım: Kurs Takip

İndirimde aldığım kursların çoğu %20'de kaldı. Sorun motivasyondan çok planlamadaydı: Hangi kursa bugün ne kadar zaman ayırmalıyım, hedef tarihime yetişir miyim? Bu soruları cevaplamak için Mobil Programlama dersi kapsamında Flutter ile **Kurs Takip** uygulamasını geliştiriyorum.

**Ne yapıyor?**
- Kursunu, toplam süresini ve bitirmek istediğin tarihi giriyorsun.
- Günde kaç dakika ayırabileceğini söylüyorsun.
- Uygulama her gün için hangi kursa kaç dakika çalışman gerektiğini hesaplıyor ve hedefin önünde mi, gerisinde mi olduğunu gösteriyor.
- Zamanlayıcıyla çalışıyorsun. Oturumlar kaydediliyor; 7 günlük grafikte ve çalışma serinde 🔥 görünüyor.
- Seçtiğin saatte günlük hatırlatma bildirimi geliyor.

**Nasıl yaptım?**
- Flutter + Riverpod ile arayüz ve durum yönetimi
- SQLite ile yerel veritabanı: kurslar, oturumlar ve ayarlar için üç tablo; ilerleme ve oturum tek transaction'da yazılıyor
- `flutter_local_notifications` ile saat dilimine duyarlı günlük bildirim
- `fl_chart` ile haftalık grafik
- 50 otomatik test; SQLite testleri bellek içi veritabanında çalışıyor

**Öğrendiklerim**
- Depolamayı değiştirmek (Hive → SQLite) kod yazmaktan çok veri taşıma işi. Eski kullanıcı verisini kaybetmemek için tek seferlik, test edilmiş bir taşıma yazdım.
- Bir commit'in iki dosyayı yanlışlıkla eski sürüme döndürdüğünü testlerim yakalayamadı. Artık uygulamayı açıp tüm sekmeleri gezen bir test var.

Kaynak kod: https://github.com/bartuortekin/udemy_tracker

*Uygulamanın Udemy ile resmi bir bağlantısı yoktur.*

---

## YouTube demo videosu senaryosu (2–3 dk)

| Süre | Görüntü | Anlatım |
| --- | --- | --- |
| 0:00–0:15 | İkon ve Bugün ekranı | "Yarım kalan kurslar için bir planlayıcı: Kurs Takip." |
| 0:15–0:45 | Kurs ekleme | Kurs adı, süre, hedef tarih. "Hedef tarihe göre günlük ihtiyaç hesaplanıyor." |
| 0:45–1:15 | Bugün ekranı | Önerilen dakikalar, durum etiketleri, günlük süreyi değiştirince planın güncellenmesi |
| 1:15–1:40 | Zamanlayıcı | Oturum başlat/bitir, ilerlemenin artması |
| 1:40–2:00 | İstatistik | Haftalık grafik, seri |
| 2:00–2:20 | Ayarlar | Hatırlatma saati, test bildirimi, JSON dışa aktarma |
| 2:20–2:40 | Kod (kısa) | `app_database.dart` şeması, test çıktısı (`flutter test`: 50 test) |
| 2:40–2:50 | Kapanış | GitHub bağlantısı |

Ekran kaydı için Android'in yerleşik ekran kaydedicisi veya `scrcpy --record demo.mp4` kullanılabilir.

## LinkedIn / sosyal medya gönderisi (kısa)

> Mobil Programlama dersi projem **Kurs Takip**'in ikinci aşaması tamam 🎉 Flutter + SQLite ile, yarım kalan çevrim içi kurslar için günlük çalışma planı çıkaran, hatırlatma gönderen ve ilerlemeyi grafiklerle gösteren bir uygulama. Kaynak kod: github.com/bartuortekin/udemy_tracker #Flutter #MobileDevelopment #SQLite
