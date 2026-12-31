# LexiFlowApp

YDS/YÖKDİL adayları için iOS kelime öğrenme uygulaması. Hobi projesi ve aynı zamanda iş analizi portföyü.
Kullanıcıyla Türkçe konuş, teknik kavramları kısa ve sade anlat. Commit mesajları İngilizce.

## Yapı
- `LexiFlowApp.swiftpm/`: uygulama (SwiftUI, MVVM + Services, iOS 16+). Xcode'da bu paket açılır, `Package.swift` tek başına açılmaz.
- `docs/`: gap analizi, PRD ve user story'ler, UAT planı.
- `Config/APIKey.swift.example`: anahtar şablonu. Derleme için `LexiFlowApp.swiftpm/App/Managers/APIKey.swift` konumunda bir kopyası bulunmalı.

## Kurallar
- API anahtarını asla commit'leme. `APIKey.swift` gitignore'da kalır.
- Kullanıcı verisi (setler ve ilerleme) uygulama yeniden derlenince de korunmalı. Model değişirse eski JSON okunabilmeli. Bundle ID'yi değiştirme.
- `main`'e doğrudan commit atma. Akış: issue → branch → küçük commit'ler → PR.
- Commit biçimi: `tür: ne yaptı` (`feat`, `fix`, `docs`, `test`, `refactor`, `chore`).
- Push ve merge öncesinde kullanıcıya sor.
- Denenmemiş bir şeyi "çalışıyor" ya da "PASS" diye yazma.
- Yeni özellik eklemeden önce sor: kapsam, benchmarking ve kullanıcı araştırmasından sonra belirlenecek.

## Durum (31 Aralık 2026)
- Aktif branch: `feat/v2-srs-quiz-analytics` (henüz push edilmedi).
- Kod yeni klasör yapısında henüz derlenip denenmedi.
- Otomatik test yok.
- `docs/03_TEST_AND_RELEASE_NOTES.md` içindeki 8 "PASS" sonucu doğrulanmadı.

## Bilinen sorunlar (kod okunarak bulundu, önce tekrar üret)
1. **Veri kaybı, yükleme:** `StorageManager.load` hata olunca da `nil` dönüyor. `StudySetStore.init` bunu "veri yok" sanıp örnek setleri açıyor, sonraki kayıtta gerçek verinin üzerine yazılıyor. "Dosya yok" ile "dosya okunamadı" ayrılmalı.
2. **Veri kaybı, örnek veri:** `loadSampleTestData()` tüm setleri siliyor, uyarı metni bunu söylemiyor.
3. **Set silme:** Kullanıcı tüm setleri silerse sonraki açılışta örnek setler geri geliyor.
4. **Tekrar mantığı:** Test cevapları, kelimenin tekrar günü gelmemiş olsa da seviyeyi artırıyor. Aynı gün 5 doğru cevap kelimeyi seviye 5'e (30 gün) çıkarıyor.
5. **Soru seçimi:** `wrongCount` doğru cevaplarla azalmıyor ve `prioritizeBySRS` önce ona baktığı için hep aynı kelimeler geliyor.
6. **Örnek içerik:** Sadece 23 kelime var ve sahte ilerlemeyle geliyor (`masteryLevel`, `wrongCount` dolu).
7. **Doküman:** Metinlerde "SM-2" yazıyor, kod sabit aralıklı Leitner kullanıyor (1, 3, 7, 14, 30 gün).

## Sıradaki adımlar
1. Paketi simülatörde derle ve çalıştır, hata varsa düzelt.
2. Sorun 1-3'ü düzelt, testlerini yaz.
3. 4 ve 5 için çözümü kullanıcıya öner, onaydan sonra uygula ve test et.
4. Benchmarking ve kullanıcı araştırması ayrı yürüyor. Sonuçları `docs/` altına gelecek ve PRD'yi güncelleyecek.
5. UAT senaryolarını gerçek cihazda dene, sonuçları kaydet.
