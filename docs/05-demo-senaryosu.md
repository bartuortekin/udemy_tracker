# Canlı Demo Senaryosu (2–3 dakika)

## Sunumdan önce

1. APK'yı telefona kur: `build/app/outputs/flutter-apk/app-release.apk` (veya `flutter run --release`).
2. Örnek veri gir (sunumda zaman kaybetmemek için):
   - "Flutter & Dart – Complete Guide", 30 saat, 20 bölüm, hedef: 3 hafta sonra
   - "SQL Bootcamp", 12 saat, 10 bölüm, hedef: 2 hafta sonra
   - "Docker Mastery", 20 saat, 15 bölüm, hedef: geçmiş bir tarih (süresi geçti durumunu göstermek için)
3. Birkaç kursa "+30 dk" ekleyerek grafikte veri oluştur.
4. Bildirim izni ver, hatırlatmayı aç.
5. Telefon ekranını yansıtmak için `scrcpy` veya Android Studio "Running Devices" kullan.

## Demo akışı

| Adım | Ekran | Göster | Söyle |
| --- | --- | --- | --- |
| 1 | Bugün | İlerleme kartı, 🔥 seri, kurs başına önerilen dakika, durum etiketleri | "Planı günlük kapasiteye ve hedef tarihlere göre uygulama hesaplıyor." |
| 2 | Bugün → ⚙ simgesi | Günlük süreyi 60'tan 90'a çıkar | "Plan anında yeniden hesaplanıyor." |
| 3 | Kurslar | Kurs kartları, ilerleme çubuğu, "+30 dk" | "Her ekleme SQLite'a tek transaction'la yazılıyor." |
| 4 | Kurslar → Çalış | Zamanlayıcıyı başlat, bitir | "Süre gerçek saatten hesaplanıyor; uygulama arka plana atılsa da doğru kalıyor." |
| 5 | İstatistik | 7 günlük grafik, toplam süre, en çok çalışılan kurs | "Bu veriler `study_sessions` tablosundan geliyor." |
| 6 | Ayarlar | Hatırlatma saati, **Test bildirimi gönder** | Bildirim telefonda görünür |
| 7 | Ayarlar → Verileri dışa aktar | Paylaş menüsü açılır | "Tüm veriler JSON yedeği olarak paylaşılabiliyor." |
| 8 | Kurslar → düzenle → sil | Onay penceresi | "Kurs silinince oturumları da `ON DELETE CASCADE` ile siliniyor." |

## Olası sorular ve cevaplar

- **Neden SQLite, neden Hive'dan geçtiniz?** Ders şartı SQLite veya uzak sunucu. Ayrıca kurs ve oturum arasında ilişki (foreign key, cascade) ve transaction gerekiyordu.
- **Eski kullanıcıların verisi ne oldu?** `LegacyHiveMigration` ilk açılışta Hive kutularını okuyup SQLite'a aktarıyor ve `settings` tablosuna bir bayrak yazıyor, böylece taşıma bir daha çalışmıyor.
- **Bildirim nasıl çalışıyor?** `flutter_local_notifications` ile cihazın saat diliminde günlük tekrar eden bir bildirim planlanıyor. Telefon yeniden başlatılınca `ScheduledNotificationBootReceiver` bildirimi tekrar kuruyor.
- **Testleri nasıl yazdınız?** SQLite testleri `sqflite_common_ffi` ile bellek içi veritabanında çalışıyor. Bildirim için `ReminderScheduler` arayüzünün sahte (fake) bir sürümü kullanılıyor.
- **Durum yönetimi?** Riverpod `ChangeNotifierProvider`. `AppStore` önce veritabanına yazıyor, sonra `notifyListeners()` çağırıyor.
- **Planlayıcı nasıl karar veriyor?** (`lib/features/planner/domain/daily_planner_service.dart`)
  1. Her kurs için günlük ihtiyaç = kalan dakika ÷ hedefe kalan gün.
  2. Kurslar aciliyete göre sıralanıyor: önce günlük ihtiyacı yüksek olan, eşitlikte hedef tarihi yakın olan.
  3. Bugünkü boş kapasite yetiyorsa her kurs ihtiyacı kadar süre alıyor. Yetmiyorsa kapasite ihtiyaçla orantılı bölünüyor ve artan dakikalar aciliyet sırasıyla dağıtılıyor.
  4. Önerilen süreyle tahmini bitiş tarihi hesaplanıp hedefle karşılaştırılıyor; 1 günden fazla fark varsa "önde" ya da "geride" gösteriliyor.
