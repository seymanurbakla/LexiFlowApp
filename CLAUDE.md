# LexiFlowApp

YDS/YÖKDİL adayları için iOS kelime öğrenme uygulaması. Hobi projesi ve aynı zamanda iş analizi portföyü.
Kullanıcıyla Türkçe konuş, teknik kavramları kısa ve sade anlat. Commit mesajları İngilizce.

## Büyük resim ve kapsam
Sade bir YDS kelime uygulaması: "Hazır YDS kelimelerinden setini kur, cümle içinde öğren, günü gelince tekrar et."
- **A) Sadeleştirme (ŞİMDİ):** 2 sekme (Setlerim, YDS Kelimeleri), set içinde Çalış ve Test, sade kart. Analiz, YDS Test, Zor Mod ve Set Seç & Test arayüzde yok, ama servis kodları ve veri alanları silinmez.
- **B) YDS Kelimeleri:** Temel/Orta/İleri hazır setler. Setin tümü veya seçilen kelimeler kullanıcının setine eklenir.
- **C) Sıfırdan set:** Örnek cümle önce hazır listeden, yoksa yapay zekâdan gelir ve kaydedilir.
- **D) Diğer özellikler:** Yalnızca kullanıcı ihtiyacı kanıtlanırsa.

Kullanıcı istemeden sonraki adıma geçme. Anlatırken bütünden parçaya git: önce büyük resim, sonra hangi adımda olduğumuz, sonra detay.

A'da alınan kararlar: "Bugünün tekrarı" yalnızca en az bir kez çalışılmış ve günü gelmiş kelimeleri sayar. Yeni kelimeler setteki "Çalış" ile başlar. "Test", anlam soran 4 şıklı sade testtir (yapay zekâsız).

## Yapı
- `LexiFlowApp.swiftpm/`: uygulama (SwiftUI, MVVM + Services, iOS 16+). Xcode'da bu paket açılır, `Package.swift` tek başına açılmaz.
- `Tests/`: birim testleri. Ayrı bir pakettir, `Sources/AppModule` uygulama kaynaklarına symlink'tir (`.swiftpm` paketine test hedefi eklenince derleme kırılıyor). Çalıştırma: `cd Tests && xcodebuild test -scheme LexiFlowTests -destination 'platform=iOS Simulator,name=iPhone 17'`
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
- Aktif branch: `feat/simplify-ui` (`feat/v2-srs-quiz-analytics` üzerinden açıldı, henüz push edilmedi). `feat/v2-srs-quiz-analytics` push edildi, PR'ı açılmadı.
- A adımı kodlandı ve iPhone 17 simülatöründe denendi. `YDSQuizView`, `ProgressAnalyticsView`, `StatsView` ve `MixSetsSelectionView` dosyaları duruyor ama arayüzden açılmıyor.
- README, PRD ve UAT hâlâ sadeleştirme öncesi arayüzü anlatıyor.
- Paket Xcode 27.3 ile derlendi ve iPhone 17 (iOS 26.2) simülatöründe açıldı. Gerçek cihazda denenmedi.
- Otomatik test yalnızca veri saklama, örnek setler ve "Bugünün tekrarı" sayımı için var (`StudySetStoreTests`, 14 test). SRS ve quiz testsiz.
- Sorun 1-3 düzeltildi (31 Aralık 2026). Okunamayan dosyanın üzerine yazılmıyor, `DataRecoveryView` açılıyor.
- `docs/03_TEST_AND_RELEASE_NOTES.md` içindeki 8 "PASS" sonucu doğrulanmadı.

## Bilinen sorunlar (kod okunarak bulundu, önce tekrar üret)
4. **Tekrar mantığı:** Test cevapları, kelimenin tekrar günü gelmemiş olsa da seviyeyi artırıyor. Aynı gün 5 doğru cevap kelimeyi seviye 5'e (30 gün) çıkarıyor.
5. **Soru seçimi:** `wrongCount` doğru cevaplarla azalmıyor ve `prioritizeBySRS` önce ona baktığı için hep aynı kelimeler geliyor.
6. **Örnek içerik:** Sadece 23 kelime var. Yeni eklenen örnekler sıfır ilerlemeyle geliyor.
7. **Doküman:** Metinlerde "SM-2" yazıyor, kod sabit aralıklı Leitner kullanıyor (1, 3, 7, 14, 30 gün).

## Sıradaki adımlar
1. Sorun 4 ve 5 için çözümü kullanıcıya öner, onaydan sonra uygula ve test et.
2. Benchmarking ve kullanıcı araştırması ayrı yürüyor. Sonuçları `docs/` altına gelecek ve PRD'yi güncelleyecek.
3. UAT senaryolarını gerçek cihazda dene, sonuçları kaydet.
