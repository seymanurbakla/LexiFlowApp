# 02 — Product Requirements Document (PRD) & User Stories

**Project:** LexiFlowApp v2.0  
**Target Platform:** iOS / iPadOS 16.0+ (Swift Playgrounds App `.swiftpm`)  
**Architecture:** SwiftUI + MVVM + Services (`SRSEngine`, `QuizGenerator`, `SpeechService`, `StorageManager`)  

---

## 1. Ürün Vizyonu ve Kapsam (Product Vision & Scope)

**LexiFlowApp v2.0**, YDS, YÖKDİL ve akademik İngilizce sınavlarına hazırlanan kullanıcıların kelime dağarcığını bilimsel **Aralıklı Tekrar (Spaced Repetition)** algoritması, **bağlamsal sınav simülasyonu** ve **çoklu duyu etkileşimi** ile kalıcı hafızaya aktarmasını sağlayan yerel-öncelikli (*local-first*) bir iOS/iPadOS uygulamasıdır.

---

## 2. Fonksiyonel Gereksinimler (Functional Requirements)

| ID | Modül | Gereksinim Tanımı | Öncelik |
| :--- | :--- | :--- | :---: |
| **FR-01** | Veri Modeli | `Word` modeli `WordCategory` (`verb`, `noun`, `adjective`, `adverb`, `phrasalVerb`, `conjunction`, `preposition`), `synonyms ([String])`, `collocation (String?)`, `masteryLevel (0-5)`, `nextReviewDate (Date)`, `wrongCount (Int)` ve `isLeech (wrongCount >= 3)` alanlarını desteklemelidir. | Must Have |
| **FR-02** | Geriye Dönük Uyumluluk | Eski JSON dosyalarından veri okunurken yeni alanlar eksikse (`init(from decoder: Decoder)`) uygulama hata vermeden varsayılan değerlerle modeli oluşturmalıdır. | Must Have |
| **FR-03** | SRS Motoru | `SRSEngine`, sağa swipe ("Biliyorum") durumunda `masteryLevel` değerini 1 artırıp (maks. 5) `nextReviewDate` değerini +1, +3, +7, +14, +30 gün olarak güncellemeli; sola swipe ("Bilmiyorum") durumunda `masteryLevel = 0`, `wrongCount += 1` ve `nextReviewDate = Date()` yapmalıdır. | Must Have |
| **FR-04** | Çok Modlu YDS Quiz | `QuizGenerator`, `.clozeTest` (çekim eklerini tanıyan cümle içi boşluk doldurma), `.synonymMatch` (eş anlamlı eşleştirme) ve `.meaning` (Türkçe anlam) modlarında 4 şıklı sorular üretmeli; eksik veri durumunda otomatik olarak `.meaning` moduna fallback yapmalıdır. | Must Have |
| **FR-05** | Çoklu Duyu & TTS | `SpeechService`, `en-US` ve `en-GB` aksanlarında `0.45` konuşma hızıyla sessiz modda dahi çalışmalı, devam eden okumaya tekrar basıldığında durdurmalıdır. | Must Have |
| **FR-06** | Öğrenme Analitiği | `ProgressAnalyticsView`, Swift `Charts` ile SRS Hakimiyet Dağılımını (Seviye 0, 1-3, 4-5), Kategori Bazlı Başarı/Hata Oranlarını ve Leech kelime aksiyonlarını göstermelidir. | Must Have |

---

## 3. User Stories & Kabul Kriterleri (Acceptance Criteria — Given/When/Then)

### US-01: YDS Odaklı Kelime Kartı ve Zengin Bağlamsal Etiketler
> **User Story:**  
> *Bir YDS adayı olarak*, çalıştığım kelimenin türünü (`partOfSpeech`), eş anlamlılarını (`synonyms`) ve kalıp kullanımını (`collocation`) kart üzerinde minimalist rozetler halinde görmek istiyorum; *böylece* kelimeyi sadece sözlük anlamıyla değil sınavdaki bağlamıyla öğrenebilirim.

**Acceptance Criteria (Kabul Kriterleri):**
- **AC-01.1 (Zengin Kart Görünümü):**
  - **Given** kullanıcının `partOfSpeech = .verb`, `synonyms = ["alleviate", "ease"]` ve `collocation = "mitigate risk"` bilgilerine sahip bir kelimesi olduğunda,
  - **When** kullanıcı `FlashcardSessionView` ekranında bu kartı görüntülediğinde,
  - **Then** kartın üst barında `VERB` rozeti ve SRS seviye noktaları (0-5), orta/alt kısmında ise `mitigate risk` eşdizim rozeti ve `≈ alleviate`, `≈ ease` etiketleri minimalist tasarımla görünmelidir.
- **AC-01.2 (Eski JSON Yedekleriyle Geriye Dönük Uyumluluk):**
  - **Given** içerisinde `partOfSpeech`, `synonyms` veya `masteryLevel` alanları bulunmayan v1.0 formatında bir JSON dosyası içe aktarıldığında,
  - **When** `JSONDecoder` `Word.init(from:)` metodunu çalıştırdığında,
  - **Then** işlem hata fırlatmadan tamamlanmalı ve eksik alanlara varsayılan değerler (`partOfSpeech = .noun`, `synonyms = []`, `masteryLevel = 0`, `wrongCount = 0`) atanmalıdır.

---

### US-02: Leitner / SM-2 Tabanlı Aralıklı Tekrar (Spaced Repetition)
> **User Story:**  
> *Bir öğrenci olarak*, bildiğim kelimelerin artan zaman aralıklarıyla (1, 3, 7, 14, 30 gün), bilmediğim kelimelerin ise hemen ve öncelikli olarak karşıma çıkmasını istiyorum; *böylece* çalışma süremi unutmaya yakın olduğum kelimelere odaklayabilirim.

**Acceptance Criteria (Kabul Kriterleri):**
- **AC-02.1 (Sağa Swipe — Biliyorum):**
  - **Given** `masteryLevel = 1` olan bir kelime kartı aktifken,
  - **When** kullanıcı kartı sağa kaydırdığında (`swipeRight`),
  - **Then** `SRSEngine` kelimenin `masteryLevel` değerini `2` yapmalı, `nextReviewDate` değerini şu andan itibaren `+3 gün` sonrasına ayarlamalı ve `UIImpactFeedbackGenerator` titreşimi üretmelidir.
- **AC-02.2 (Sola Swipe — Bilmiyorum & Leech Tespiti):**
  - **Given** `masteryLevel = 3` ve `wrongCount = 2` olan bir kelime kartı aktifken,
  - **When** kullanıcı kartı sola kaydırdığında (`swipeLeft`),
  - **Then** `masteryLevel` `0`'a sıfırlanmalı, `wrongCount` `3` olmalı, `isLeech` özelliği `true` dönmeli ve `nextReviewDate` anlık zamana (`Date()`) eşitlenmelidir.
- **AC-02.3 (Günlük Tekrar Kuyruğu Sıralaması):**
  - **Given** kelime havuzunda `nextReviewDate <= Date()` olan birden fazla kelime bulunduğunda,
  - **When** `SRSEngine.getDueWords(from:)` çağrıldığında,
  - **Then** yalnızca tekrar zamanı gelmiş kelimeler dönmeli ve liste `wrongCount` değeri en yüksek olandan en düşüğe doğru sıralanmalıdır.

---

### US-03: YDS Bağlamsal Boşluk Doldurma (Cloze Test) Simülasyonu
> **User Story:**  
> *Bir YDS adayı olarak*, kelimenin örnek cümlesindeki hedef kelimenin (çekim ekleri dahil) gizlendiği ve şıkların aynı kelime türünden seçildiği boşluk doldurma soruları çözmek istiyorum; *böylece* gerçek YDS cümle tamamlama ve kelime sorularına hazırlanabilirim.

**Acceptance Criteria (Kabul Kriterleri):**
- **AC-03.1 (Çekim Eki Duyarlı Maskeleme):**
  - **Given** hedef kelimesi `"Mitigate"` (`partOfSpeech: .verb`) ve örnek cümlesi `"The new policy mitigated the negative effects."` olan bir kayıt bulunduğunda,
  - **When** `QuizGenerator` `.clozeTest` modunda soru ürettiğinde,
  - **Then** soru metni `"The new policy ________ the negative effects."` şeklinde maskelenmeli ve 4 şık (`Verb` kategorisindeki 3 çeldirici + `"Mitigate"`) üretilmelidir.
- **AC-03.2 (Otomatik Fallback Mekanizması):**
  - **Given** örnek cümlesi boş olan veya hedef kelimenin cümlede yer almadığı bir kelime seçildiğinde,
  - **When** `.clozeTest` modunda soru üretilmeye çalışıldığında,
  - **Then** sistem çökmemeli veya boş soru göstermemeli; otomatik olarak `.meaning` (Klasik Türkçe Anlam) modunda geçerli bir soru üretmelidir.

---

### US-04: YDS Eş Anlam (Synonym Match) ve Çözüm Açıklaması
> **User Story:**  
> *Bir kullanıcı olarak*, hedef kelimenin İngilizce eş anlamlısını şıklar arasından bulmak ve cevabımdan hemen sonra kelimenin tüm YDS özetini (Türkçe anlam, eş anlamlılar, collocation, örnek cümle) görmek istiyorum; *böylece* yanlış yaptığımda dahi anında öğrenebilirim.

**Acceptance Criteria (Kabul Kriterleri):**
- **AC-04.1 (Synonym Match Soru Üretimi):**
  - **Given** пользователь `YDSQuizView` ekranında `"Eş Anlam"` modunu seçtiğinde,
  - **When** `QuizGenerator` soru havuzunu oluşturduğunda,
  - **Then** `synonyms` listesi dolu olan kelimeler filtrelenmeli, doğru cevap olarak `word.synonyms.randomElement()` atanmalı ve diğer kelimelerin eş anlamlılarından 3 çeldirici eklenmelidir.
- **AC-04.2 (Anlık SRS Güncellemesi ve Çözüm Kartı):**
  - **Given** kullanıcı A-B-C-D şıklarından birine dokunduğunda,
  - **When** seçilen şık yanlış ise,
  - **Then** seçilen şık kırmızı, doğru şık yeşil renkle vurgulanmalı, `SRSEngine.processReview(for: word, isKnown: false)` ile kelimenin `wrongCount` değeri 1 artırılıp kalıcı hafızaya kaydedilmeli ve alt kısımda YDS Çözüm Özeti kartı ile `"Sonraki Soru"` butonu açılmalıdır.

---

### US-05: Çoklu Duyu Deneyimi (US/UK Telaffuz & Haptics)
> **User Story:**  
> *Bir dil öğrencisi olarak*, kelimelerin ve örnek cümlelerin telaffuzunu Amerikan (`en-US`) veya İngiliz (`en-GB`) aksanında net bir hızda dinlemek istiyorum; *böylece* işitsel hafızamı da devreye sokabilirim.

**Acceptance Criteria (Kabul Kriterleri):**
- **AC-05.1 (Aksan Seçimi ve Akademik Hız):**
  - **Given** kullanıcı aksan menüsünden `en-GB` (İngiliz) veya `en-US` (Amerikan) seçtiğinde,
  - **When** kelime veya örnek cümle yanındaki hoparlör (`speaker.wave.2.fill`) butonuna dokunduğunda,
  - **Then** cihaz sessiz modda olsa bile `AVAudioSession` (`.playback`) üzerinden `rate = 0.45` hızında sesli okuma başlamalıdır.
- **AC-05.2 (Tekrar Basıldığında Durdurma):**
  - **Given** `SpeechService` bir metni sesli okumaya devam ederken,
  - **When** kullanıcı hoparlör butonuna tekrar bastığında veya kartı kaydırdığında,
  - **Then** `stopSpeaking()` çağrılarak mevcut seslendirme anında kesilmelidir.

---

### US-06: Swift Charts ile Öğrenme Analitiği ve İnatçı Kelime (Leech) Kurtarma
> **User Story:**  
> *Bir öğrenci olarak*, kelime hakimiyet dağılımımı ve hangi kelime kategorisinde (*Phrasal Verb*, *Conjunction* vb.) daha çok hata yaptığımı grafiklerle görmek ve 3+ kez hata yaptığım inatçı kelimeleri tek dokunuşla tekrar çalışmak istiyorum.

**Acceptance Criteria (Kabul Kriterleri):**
- **AC-06.1 (Hakimiyet ve Kategori Grafikleri):**
  - **Given** kullanıcı alt menüden **Analiz (`ProgressAnalyticsView`)** sekmesini açtığında,
  - **When** ekran yüklendiğinde,
  - **Then** Swift `Charts` ile "Yeni (Seviye 0)", "Öğreniliyor (Seviye 1-3)" ve "Kalıcı Hafızada (Seviye 4-5)" dağılımı ile `WordCategory` bazlı yatay başarı/hata grafiği görüntülenmelidir.
- **AC-06.2 (Leech Words Tek Dokunuşla Tekrar):**
  - **Given** kullanıcının `wrongCount >= 3` olan en az 1 inatçı kelimesi (`isLeech == true`) bulunduğunda,
  - **When** kullanıcı Analiz ekranındaki `"Kartlarla Tekrar Çalış"` veya `"YDS Testi Çöz"` aksiyon butonuna dokunduğunda,
  - **Then** yalnızca bu inatçı kelimelerden oluşan özel bir çalışma/test oturumu başlatılmalıdır.
