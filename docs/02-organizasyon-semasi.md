# Proje Yürütücüsü ve Ekip Organizasyon Şeması

Proje **tek kişilik ekip** tarafından yürütülmektedir. Ödevde tanımlanan tüm roller aynı kişide toplanmıştır. Her rolün sorumlulukları yine de ayrı tanımlandı; iş kalemleri ve performans kaydı bu rollere göre tutulur.

```mermaid
flowchart TD
    PY["Proje Yürütücüsü<br/>Bartu Örtekin"]
    PY --> DEV["Mobil Geliştirme<br/>Bartu Örtekin"]
    PY --> DATA["Veri Yönetimi<br/>Bartu Örtekin"]
    PY --> QA["Test ve Kalite<br/>Bartu Örtekin"]
    PY --> PR["Halkla İlişkiler ve Dokümantasyon<br/>Bartu Örtekin"]
```

| Rol | Sorumluluklar | Çıktılar |
| --- | --- | --- |
| Proje yürütücüsü | Planlama, iş kalemlerinin takibi, performans kaydı, sunumlar | İş planı, haftalık raporlar, performans kaydı |
| Mobil geliştirme | Flutter ekranları, durum yönetimi, bildirimler | `lib/` altındaki kod |
| Veri yönetimi | SQLite şeması, repository'ler, veri taşıma, yedekleme | `lib/core/database`, `*_repository.dart` |
| Test ve kalite | Birim ve widget testleri, statik analiz, cihaz testleri | `test/`, `flutter analyze` çıktısı |
| Halkla ilişkiler ve dokümantasyon | Blog yazısı, demo videosu, README, final raporu | `docs/`, README, YouTube/blog bağlantıları |

Ekip tek kişiden oluştuğu için tüm iş kalemleri proje yürütücüsüne atanmıştır. Ayrıntılar `03-performans-kaydi.md` dosyasındadır.
