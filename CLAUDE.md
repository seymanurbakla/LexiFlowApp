# LexiFlowApp

YDS/YÖKDİL adayları için iOS ve Android kelime öğrenme uygulaması. Hobi projesi ve aynı zamanda iş analizi portföyü.
Kullanıcıyla Türkçe konuş, teknik kavramları kısa ve sade anlat. Commit mesajları İngilizce.

## Büyük resim ve kapsam
Sade bir YDS kelime uygulaması: "Hazır YDS kelimelerinden setini kur, cümle içinde öğren, günü gelince tekrar et."
- **A) Sadeleştirme (yapıldı):** 4 sekme, her sekme tek bir soruya cevap verir: Setlerim (bugün ne çalışacağım?), YDS Kelimeleri (yeni kelimeyi nereden bulurum?), Test (ne kadar biliyorum?), İlerleme (ne durumdayım?). Aynı bilgi veya işlem iki yerde durmaz. Zor Mod (yapay zekâ testi) arayüzde yok, ama servis kodları ve veri alanları silinmez.
- **B) YDS Kelimeleri (yapıldı):** Temel/Orta/İleri hazır setler. Setin tümü veya seçilen kelimeler kullanıcının setine eklenir. 300 kelime hedefi tamamlandı (120 Temel, 100 Orta, 80 İleri). Kelimeler `docs/yds-kelime-sayimi.csv` içinden seçildi. İlk 180 kelimeyi kullanıcı onayladı, son 120 için kararı Claude'a bıraktı.
- **C) Sıfırdan set:** İki adım. **C1 (yapıldı):** yazılan kelime hazır listede varsa bilgileri tek dokunuşla dolar. **C2 (başlanmadı, kullanıcının anahtar kararını bekliyor):** listede yoksa kart cümlesi, test cümlesi ve önemli kelimeler yapay zekâdan gelir.
- **D) Diğer özellikler:** Yalnızca kullanıcı ihtiyacı kanıtlanırsa.
- **Test ve çalışma iyileştirmeleri (yapıldı, C'den önce):** Kullanıcı gerçek telefonda deneyip istedi, 4 adım: (1) şıkların anlamı ve kart karıştırma, (2) yarım testin kaldığı yerden devam etmesi, (3) türlere göre doğruluk ve soru sayısı ("Hangi türde iyiyim?" grafiğinin yerine, yalnızca test cevapları, 10 sorudan azsa yüzde yok), (4) hazır kelimelere yalnızca testte çıkan ikinci cümle ve cümledeki önemli kelimeler.

Kullanıcı istemeden sonraki adıma geçme. Anlatırken bütünden parçaya git: önce büyük resim, sonra hangi adımda olduğumuz, sonra detay.

A'da alınan kararlar: "Bugünün tekrarı" yalnızca en az bir kez çalışılmış ve günü gelmiş kelimeleri sayar. Yeni kelimeler setteki "Bugünün kelimeleri" veya "Bütün set" ile başlar. Uygulamada tek bir test vardır (`TestSetupView` → `YDSQuizView`): önce kelimeler ve soru türü seçilir. İki soru türü vardır: Boşluk Doldurma ve Eş Anlam. "Anlam" kartla aynı şeyi sorduğu için seçimden çıktı, `QuizMode.meaning` eski yarım testler ve yedek soru için durur: cümlesi veya eş anlamlısı olmayan kelimede Türkçe anlam verilir, dört İngilizce kelimeden doğrusu seçilir. Setin içindeki "Test" aynı ekranı o set seçili açar. Renkler tek yerde, `Theme.swift` içinde durur (gece mavisi ve şeftali). Yeşil ve kırmızı yalnızca doğru ve yanlış cevap içindir. "Hata Oranı %" grafiği uydurma katsayılarla hesaplandığı için gösterilmez.

B'de alınan kararlar: Kelimeler `app/assets/yds_words.json` içinde, internetsiz gelir. Bu sekmede çalışma ve test yoktur. Bir kelime kullanıcının herhangi bir setinde varsa (büyük/küçük harf fark etmez) tekrar eklenmez. Eklenen kelime sıfır ilerlemeyle başlar. 23 örnek kelime kaldırıldı: yeni kullanıcı boş listeyle başlar, eski kullanıcının örnek setleri durur. ÖSYM kitapçıklarından yalnızca kelime sayıldı, soru veya cümle alınmaz. Örnek cümleler özgün yazılır.

C1'de alınan kararlar: "Hazır listede var: Bilgileri doldur" düğmesi yalnızca boş alanları doldurur, kullanıcının yazdığını ve kelimenin ilerlemesini değiştirmez. Kullanıcı başka bir tür seçtiyse veya doldurulacak alan kalmadıysa düğme görünmez. Kelime tam yazımıyla aranır, büyük/küçük harf fark etmez (`findYdsWord`).

Tekrar kuralları (`app/`): (1) Doğru cevap seviyeyi yalnızca kelimenin tekrar günü geldiyse yükseltir. Yanlış cevap her zaman sıfırlar. (2) Test önce günü gelenleri, sonra hiç çalışılmamışları, en son bekleyenleri sorar. Grup içi sıra rastgeledir. Doğru cevabın eş anlamlısı olan veya onunla ortak eş anlamlısı bulunan kelime ve onun eş anlamlıları yanlış şık olmaz. (3) 3+ yanlışlı kelime seviye 3'e ulaşınca "zor" listesinden çıkar, yanlış sayısı silinmez. Eski seviyeler geri alınmaz. (4) "Zor Kelimelerim"deki "Çalış", günü gelmemiş zor kelimeleri de açar. Kural 1 orada da geçerlidir. (5) Günlük yeni kelime sınırı (Ayarlar: 5, 10, 20, varsayılan 5) tüm setler için ortaktır ve yalnızca setteki "Bugünün kelimeleri"nde hiç çalışılmamış kelimeleri kapsar. "Bütün set" sınırsızdır, günü gelmemişleri de açar. Orada ilk kez görülen kelime de günlük sayaca yazılır, yani diğer setlerde o gün yeni kelime çıkmayabilir (bilinçli karar). Günü gelen tekrarlar kısıtlanmaz. Kelime, kartta ilk cevabını alınca sayılır, test sayılmaz. "5 kelime daha" o günün toplamını artırır. Sayaç ve sınır `shared_preferences` içindedir, set yedeğine girmez. (6) Kartlar her çalışmada rastgele sırayla gelir, çalışılmış kelimeler hep yenilerden önce. Günün yeni kelimeleri setten rastgele seçilir. (7) Yarım test her cevaptan sonra saklanır (`open_test.dart`, `shared_preferences`, yedeğe girmez). Tek yarım test vardır: yeni testin ilk cevabı eskisinin yerine geçer, test bitince silinir. Silinen kelimenin sorusu atlanır. "Önceki" ile cevaplanmış sorulara bakılabilir, cevap değişmez. "Devam Et" her yerden ilk cevaplanmamış soruya gider. (8) İlerleme'deki "Hangi türde zorlanıyorum?" yalnızca test cevaplarını sayar (`testAnswersByType`, `shared_preferences`, yedeğe girmez). Kartlar ve "Yanlışları Tekrar Çöz" sayılmaz. 10 sorudan azsa yüzde yerine "henüz az soru" yazar, en zor tür en üsttedir. (9) Boşluk doldurma, hazır kelimelerde `yds_words.json` içindeki `testSentence` cümlesini sorar. Cevaptan sonra cümle öbek öbek çevirisiyle (`testChunks`), altında bütün çevirisiyle görünür. Eş Anlam açıklaması da aynı cümleyi gösterir. Kartın arkasında kart cümlesi aynı biçimde durur (`exampleChunks`), kullanıcı kart cümlesini değiştirdiyse hazır öbekler gösterilmez. "Cümledeki önemli kelimeler" listesi kalktı, yerini dokunulan kelimeler aldı (`keyWords` dosyada durur, gösterilmez). Öbekler de sete kopyalanmaz. Cümle sete kopyalanmaz, kelime ve türüyle aranır (`test_sentence.dart`). İkinci cümlesi olmayan kelime kart cümlesiyle sorulur. Yeni test cümlesi: kelime bir kez geçer, tek şık uyar, kart cümlesinden ve kitapçıklardan farklıdır. (10) Boşluk doldurma cümlesindeki kelimelere cevaptan önce ve sonra dokunulabilir (`glossed_text.dart`, `yds_words.json` içindeki `testGlosses`). Panelde yalnızca kelime, türü, cümledeki anlamı, dinleme ve "Sete ekle" durur. Boşluk ve sorulan kelime dokunulmaz, cevap ele verilmez. Anlamı yazılmamış kelime düz metin kalır. Dokunmak skoru ve tekrar seviyesini değiştirmez. Zamir panelde "Zamir" görünür, sete isim olarak kaydedilir. Eklenen kelime 300 hazır kelimeden biriyse ve türü aynıysa hazır kaydıyla gelir. Yeni bir ayar anahtarı `StudyStats.keys`, `AppSettings.keys` veya `OpenTest.keys` içine yazılmazsa uygulama onu saklayamaz.

Eş anlamlılar ve kalıp, kartın arkasında ve test açıklamasında görünür (`wordDetails`, `widgets.dart`). Boş alanın başlığı da gösterilmez.

## Yapı
- `app/`: **asıl uygulama.** Flutter ile tek kod, iki telefon. Yeni işler burada yapılır. Mantık `lib/`, ekranlar `lib/screens/`, renkler `lib/theme.dart`, testler `test/` içinde. Kelime okuma sistem sesini kullanır (`AppDelegate.swift`, `MainActivity.kt`).
- `LexiFlowApp.swiftpm/`: ilk sürüm (SwiftUI, yalnızca iOS 16+). Referans olarak duruyor, yeni özellik eklenmez. Silme kararı kullanıcının. Xcode'da bu paket açılır, `Package.swift` tek başına açılmaz.
- `Tests/`: ilk (SwiftUI) sürümün birim testleri. Ayrı bir pakettir, `Sources/AppModule` uygulama kaynaklarına symlink'tir (`.swiftpm` paketine test hedefi eklenince derleme kırılıyor). Çalıştırma: `cd Tests && xcodebuild test -scheme LexiFlowTests -destination 'platform=iOS Simulator,name=iPhone 17'`
- `docs/`: gap analizi, PRD ve user story'ler, UAT planı.
- `Config/APIKey.swift.example`: anahtar şablonu. Derleme için `LexiFlowApp.swiftpm/App/Managers/APIKey.swift` konumunda bir kopyası bulunmalı.

## Flutter komutları
Flutter 3.50.4, Java ve Android SDK bu Mac'te kurulu ama PATH'te değil. Eski `~/development/flutter` (3.29) Xcode 27 ile kullanılmaz.

```bash
export PATH=~/development/flutter-3.50.4/flutter/bin:~/Library/Android/sdk/platform-tools:~/Library/Android/sdk/emulator:$PATH
cd app && flutter analyze && flutter test
```

Sanal Android telefonu: `emulator -avd lexiflow_pixel`. CocoaPods kurulu değil, eklenen iOS paketleri Swift Package Manager desteklemeli. Yapay zekâ anahtarı için `app/README.md`.

## Kurallar
- API anahtarını asla commit'leme. `APIKey.swift` gitignore'da kalır.
- Kullanıcı verisi (setler ve ilerleme) uygulama yeniden derlenince de korunmalı. Model değişirse eski JSON okunabilmeli. Bundle ID'yi (Android'de `applicationId`) değiştirme. Flutter sürümü ilk sürümün dosyasını (`AppStorage/lexiflow_data.json`, tarihler 2001'den beri saniye) ve ayar anahtarlarını aynen kullanır.
- `main`'e doğrudan commit atma. Akış: issue → branch → küçük commit'ler → PR.
- Commit biçimi: `tür: ne yaptı` (`feat`, `fix`, `docs`, `test`, `refactor`, `chore`).
- Push ve merge öncesinde kullanıcıya sor.
- Denenmemiş bir şeyi "çalışıyor" ya da "PASS" diye yazma.
- Yeni özellik eklemeden önce sor: kapsam, benchmarking ve kullanıcı araştırmasından sonra belirlenecek.

## Durum (2 Ocak 2027)
- PR #3 (Flutter uygulaması, YDS kelimeleri, zor kelime çalışması, günlük sınır) ve PR #5 (ikinci 60 kelime, çift doğru şık düzeltmesi) `main`'e birleşti (1 Ocak 2027). PR #7 ve PR #9 ile 300 kelime tamamlandı. PR #11, PR #13, PR #15 ve PR #17 ile test ve çalışma iyileştirmelerinin 4 adımı da birleşti. Bu dört yenilik gerçek telefonda henüz denenmedi.
- Uygulama Flutter'a taşındı (React Native ve Skip ile karşılaştırılarak seçildi). Zor Mod taşınmadı, kodu ilk sürümde duruyor.
- iPhone 17 (iOS 26.2) simülatöründe ve Android 16 (API 36) emülatöründe denendi. İlk sürümün verisi üzerine kurulumda korundu, iPhone yedeği Android'de açıldı. Kullanıcı uygulamayı gerçek telefonda denedi, sesler çalışıyor (2 Ocak 2027). Yapay zekâ cümlesi denenmedi.
- Şıkların anlamı ve karıştırma düğmesi iPhone 17 (iOS 26.2) simülatöründe ve Android 16 emülatöründe denendi.
- Yarım teste devam etme iPhone 17 (iOS 26.2) simülatöründe ve Android 16 emülatöründe uygulama kapatılıp açılarak denendi.
- Kelimeye dokunma (PR #28) ve öbek öbek çeviri (PR #30), 300 kelimenin verisiyle iPhone 16e (iOS 26.2) simülatöründe ve Android 16 emülatöründe denendi: cevaptan önce kelimeye dokunma, yeni sete ekleme, cevap sonrası açıklama, kartın arkası, iPhone'da bir Eş Anlam sorusu. Android'de eski verinin üzerine kuruldu, setler durdu, yarım test ve eklenen kelime yeniden açılınca geri geldi. 300 kelimenin anlam ve öbeklerini Claude yazdı, kullanıcı henüz gözden geçirmedi (şüpheliler `docs/yds-test-cumleleri.md` başında). Gerçek telefonda denenmedi.
- Android 16 emülatöründe testte "Önceki" ile geri bakma ve "Bütün set" kartlarının açılması da denendi.
- İki soru türü ve Türkçeden İngilizceye yedek soru (PR #26 ile birleşti) iPhone 16e (iOS 26.2) simülatöründe cümlesiz bir kelimeyle denendi. Android'de ve gerçek telefonda denenmedi.
- Bütün seti çalışma (PR #24 ile birleşti) iPhone 17 (iOS 26.2) simülatöründe 5 kelimelik bir setle sonuna kadar denendi, 20 kelimelik sette yalnızca açıldığına bakıldı. Gerçek telefonda denenmedi.
- Testte geri bakma (PR #22 ile birleşti) iPhone 17 (iOS 26.2) simülatöründe denendi: bir yanlış ve bir doğru cevap, geri gidip devam etme, kapatıp açma, büyük yazı. Testin sonuna kadar gidilmedi. Gerçek telefonda denenmedi.
- Türlere göre doğruluk iPhone 17 (iOS 26.2) simülatöründe denendi: bir gerçek test cevabı, yüzdeler için örnek sayılar. Android 16 emülatöründe 30 gerçek test cevabıyla denendi, tekrar turu sayılmadı.
- Test cümleleri ve önemli kelimeler iPhone 17 (iOS 26.2) simülatöründe, daha önce eklenmiş bir sette bir soruyla denendi. Android 16 emülatöründe 30 soruyla denendi.
- YDS Kelimeleri sekmesi iPhone 17 (iOS 26.2) simülatöründe ve Android 16 emülatöründe denendi: boş başlangıç, tümünü ekleme (iPhone), kalanları ve seçilenleri ekleme (Android), yeniden açılınca kaydın durması, Android'de eski setlerin güncellemede korunması.
- Zor kelime çalışması, kartın arkası ve test açıklaması iPhone 17 (iOS 26.2) simülatöründe denendi. Android'de denenmedi.
- İkinci 60 kelime iPhone 17 (iOS 26.2) simülatöründe denendi: liste ve "YDS Temel 2"yi ekleme. 300 kelimelik sürümde 15 setin listede göründüğüne bakıldı. Android 16 emülatöründe aynı sürüm eski verinin üzerine kuruldu, "YDS Temel 4" eklendi ve test başlatıldı.
- Günlük sınır iPhone 17 (iOS 26.2) simülatöründe ve Android 16 emülatöründe denendi: iki set, kapatıp açma, "5 kelime daha", ayar değişikliği. Gün değişimi Android'de kayıtlı tarih bir gün geri alınarak denendi.
- Hazır listeden doldurma (C1, PR #20 ile birleşti) iPhone SE (iOS 26.2) simülatöründe büyük yazıyla bir kelimeyle denendi. Android 16 emülatöründe dört kelimeyle denendi: boş kelime, anlamı yazılmış kelime, listede olmayan kelime, tür seçimi, yeniden açılınca kaydın durması ve testte ikinci cümlenin gelmesi. Gerçek telefonda denenmedi.
- `flutter test`: 101 test geçiyor (saklama, tekrar, soru üretimi, hazır kelimeler, istatistik, ekran akışları).
- Android release paketi şu an geçici (debug) anahtarla imzalanıyor. Google Play'den önce kalıcı imza anahtarı gerekir.
- README güncel uygulamayı anlatıyor. Gap analizi, PRD ve UAT hâlâ ilk sürümü anlatıyor.
- Sorun 1-3 iki sürümde, 4 ve 5 (tekrar mantığı ve soru seçimi) yalnızca Flutter sürümünde düzeltildi (31 Aralık 2026). Okunamayan dosyanın üzerine yazılmıyor, `DataRecoveryView` açılıyor.
- `docs/03_TEST_AND_RELEASE_NOTES.md` içindeki 8 "PASS" sonucu doğrulanmadı.

## Bilinen sorunlar (kod okunarak bulundu, önce tekrar üret)
7. **Doküman:** Metinlerde "SM-2" yazıyor, kod sabit aralıklı Leitner kullanıyor (1, 3, 7, 14, 30 gün).

## Sıradaki adımlar
1. Benchmarking ve kullanıcı araştırması ayrı yürüyor. Sonuçları `docs/` altına gelecek ve PRD'yi güncelleyecek.
2. UAT senaryolarını gerçek cihazda dene, sonuçları kaydet.
