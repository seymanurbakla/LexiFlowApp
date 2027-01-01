# 01 — Gap Analysis & Product Benchmark Report (As-Is v1.0 vs. To-Be v2.0)

**Project:** LexiFlowApp — Academic & YDS/YÖKDİL Vocabulary Mastery Platform  
**Document Version:** 2.0  
**Methodology:** BABOK v3 (Business Analysis Body of Knowledge) — Current State vs. Future State Assessment  

---

## 1. Executive Summary (Yönetici Özeti)

**LexiFlowApp v1.0 (As-Is)**, kullanıcıların kendi kelime setlerini oluşturup temel iki yönlü kartlarla (*Flashcard*) ve tek tip çoktan seçmeli testlerle çalışabildiği yalın bir kelime ezberleme uygulaması olarak tasarlanmıştır. Ancak akademik İngilizce sınavlarına (**YDS, YÖKDİL, e-YDS, TOEFL, IELTS**) hazırlanan adayların bilişsel ihtiyaçları incelendiğinde, salt kelime-anlam eşleştirmesinin uzun süreli hafıza (*Long-Term Retention*) ve bağlamsal soru çözümü (*Contextual Comprehension*) için yetersiz kaldığı tespit edilmiştir.

**LexiFlowApp v2.0 (To-Be)** dönüşümü ile uygulama; **Aralıklı Tekrar Motoru (Leitner / SM-2 Spaced Repetition)**, **Çok Modlu YDS Sınav Simülatörü (Cloze Test, Synonym Restatement, Meaning)**, **Çoklu Duyu Deneyimi (US/UK TTS & Haptics)** ve **Veri Odaklı Öğrenme Analitiği (Swift Charts & Leech Detection)** bileşenlerine sahip uçtan uca bir akademik dil öğrenme ürününe yükseltilmiştir.

---

## 2. Pedagojik ve Bilişsel Gerekçe: Ebbinghaus Unutma Eğrisi (Forgetting Curve)

Alman psikolog **Hermann Ebbinghaus** tarafından modellenen *Unutma Eğrisi (Forgetting Curve)* formülüne göre, tekrar edilmeyen yeni bilgilerin hafızada kalma oranı zamanla üstel olarak düşer:

$$R = e^{-\frac{t}{S}}$$

* **$R$ (Retrievability / Hatırlanabilirlik):** Bilginin geri çağrılabilme olasılığı
* **$t$ (Time / Zaman):** Son öğrenme/tekrar üzerinden geçen süre
* **$S$ (Stability / Hafıza Gücü):** Tekrarlarla artan bellek sağlamlığı

### Neden Klasik (`isKnown: Bool`) Yaklaşım Yetersizdir?
1. **Tek Seferlik Öğrenme Yanılsaması:** v1.0'da kullanıcı bir kartı sağa kaydırdığında (`isKnown = true`), kart bir daha gösterilmiyordu. Ebbinghaus modeline göre ilk öğrenmeden **24 saat sonra kelimelerin ~%65'i**, **7 gün sonra ise ~%80'i** unutulmaktadır.
2. **Optimal Tekrar Noktası (Spaced Repetition):** Hafıza izini (*memory trace*) güçlendirmenin en verimli yolu, bilgi tam unutulmaya yüz tuttuğu anda tekrar etmektir. LexiFlowApp v2.0 içerisindeki **SRSEngine**, her başarılı tekrarda aralığı katlayarak artırır:
   - **Seviye 1:** $+1$ Gün (*İlk konsolidasyon*)
   - **Seviye 2:** $+3$ Gün (*Kısa vadeli pekiştirme*)
   - **Seviye 3:** $+7$ Gün (*Orta vadeli aktarım*)
   - **Seviye 4:** $+14$ Gün (*Derin kodlama*)
   - **Seviye 5:** $+30$ Gün (*Kalıcı hafıza / Long-term mastery*)
3. **İnatçı Kelime Tespiti (Leech Detection):** 3 veya daha fazla kez yanlış yanıtlanan (`wrongCount >= 3`) kelimeler **Leech (İnatçı Kelime)** olarak işaretlenir, günlük tekrar kuyruğunun en başına alınır ve bağlamsal ipuçlarıyla (*Collocation* + *Synonyms*) desteklenir.

---

## 3. As-Is (v1.0) vs. To-Be (v2.0) Gap Analysis Tablosu

| Boyut / Modül | As-Is (LexiFlowApp v1.0) | To-Be (LexiFlowApp v2.0) | Gap (Fark) & İş Değeri (Business Value) |
| :--- | :--- | :--- | :--- |
| **Veri Modeli (`Word`)** | Sadece `word`, `meaning`, `exampleSentence`, `isKnown: Bool`. | `partOfSpeech` (`WordCategory`), `synonyms`, `collocation`, `masteryLevel (0-5)`, `nextReviewDate`, `wrongCount`, `isLeech`. | **Yüksek:** YDS sınavlarında doğrudan ölçülen kelime türü, eş anlam ve eşdizim (*collocation*) yetkinliği eklendi; geriye dönük JSON uyumluluğu korundu. |
| **Tekrar Algoritması (SRS)** | İkili durum (`Biliyorum` / `Bilmiyorum`). Bilinen kartlar desteden tamamen çıkar. | Leitner / hafifletilmiş SM-2 tabanlı `SRSEngine`. Seviye 1-5 arası dinamik tarih ataması (+1, +3, +7, +14, +30 gün). | **Kritik:** Ebbinghaus eğrisine karşı bilimsel koruma sağlandı; `getDueWords` ile günlük akıllı çalışma kuyruğu oluşturuldu. |
| **Sınav & Değerlendirme** | Yalnızca klasik İngilizce $\rightarrow$ Türkçe anlam testi. | **3 Modlu `YDSQuizView`:**<br>1. Bağlamsal Boşluk Doldurma (`Cloze Test`)<br>2. Eş Anlam (`Synonym Match`)<br>3. Klasik Anlam (`Meaning`) + Kategori Filtresi. | **Kritik:** Gerçek YDS/YÖKDİL soru tipleri simüle edildi; çekim eklerini (`-ed`, `-ing`, `-s`, düzensiz fiiller) tanıyan akıllı cümle maskeleme eklendi. |
| **Çoklu Duyu (Multi-Sensory)** | Sabit tek aksan okuma, sınırlı dokunsal geri bildirim. | `SpeechService` ile **US (`en-US`) / UK (`en-GB`)** aksan seçimi, `0.45` akademik konuşma hızı, sessiz mod desteği ve Haptic Feedback. | **Orta-Yüksek:** İşitsel + görsel + dokunsal (*kinestetik*) kodlama birleştirilerek kelime tutma oranı artırıldı. |
| **Öğrenme Analitiği** | Sadece toplam öğrenilen kelime sayısı ve basit seri sayacı. | **Swift Charts (`ProgressAnalyticsView`):**<br>• Hakimiyet Dağılımı (Yeni / Öğreniliyor / Kalıcı)<br>• Kategori Bazlı Hata & Hakimiyet Bar Grafiği<br>• Leech Aksiyon Kartı. | **Yüksek:** Kullanıcıya hangi kelime türünde (*Phrasal Verb*, *Conjunction* vb.) zayıf olduğunu gösteren eyleme dönüştürülebilir analitik sunuldu. |

---

## 4. Rekabetçi Benchmark Analizi (Global & Yerel Uygulamalar)

| Özellik / Kriter | Anki | Quizlet | Klasik Yerel YDS Uygulamaları | **LexiFlowApp v2.0** |
| :--- | :---: | :---: | :---: | :---: |
| **Spaced Repetition (SRS)** | ✅ Gelişmiş (Karmaşık ayar) | ⚠️ Sınırlı | ❌ Genellikle Yok | ✅ **Otomatik Leitner / SM-2 (0-5 Seviye)** |
| **YDS Odaklı Veri Yapısı (Collocation & Synonym)** | ❌ Manuel şablon gerekir | ❌ Yalnızca Ön/Arka | ⚠️ Sabit Liste | ✅ **Yerleşik `WordCategory`, `Synonyms`, `Collocation`** |
| **Dinamik Cloze Test (Çekim Eki Duyarlı)** | ⚠️ Eklenti gerektirir | ❌ Yok | ⚠️ Statik soru bankası | ✅ **Regex Tabanlı Canlı Çekim Eki Maskeleme** |
| **Aynı Kelime Türünden Akıllı Çeldirici (POS Distractors)** | ❌ Yok | ❌ Rastgele şık | ✅ Sabit şıklar | ✅ **Aynı `WordCategory` Havuzundan Dinamik Çeldirici** |
| **Kategori Bazlı Zayıflık Analizi (Swift Charts)** | ⚠️ Karmaşık tablolar | ❌ Yok | ❌ Yok | ✅ **iOS 16+ Swift Charts Görselleştirmesi** |
| **İnatçı Kelime (Leech) Otomatik Kurtarma** | ⚠️ Sadece etiketler | ❌ Yok | ❌ Yok | ✅ **Tek Dokunuşla Leech Flashcard & Quiz Modu** |
| **Çevrimdışı Kalıcılık & JSON Yedekleme** | ✅ Var | ⚠️ Ücretli | ❌ Yok | ✅ **Tam Offline (`FileManager` + `UserDefaults` + JSON Export/Import)** |

---

## 5. Sonuç ve Stratejik Kazanımlar

1. **Bilişsel Yükün Azaltılması:** Kullanıcı hangi gün hangi kelimeyi tekrar edeceğini düşünmez; `SRSEngine.getDueWords` her gün önceliklendirilmiş listeyi otomatik hazırlar.
2. **Sınav Odaklı Transfer:** Kelimeyi sadece Türkçe karşılığıyla değil, YDS'de karşısına çıkacağı **cümle içi boşluk doldurma (Cloze)** ve **eş anlamlı kelime (Restatement)** formatlarında öğrenir.
3. **Veri KaybıSız Geçiş (Zero-Migration Friction):** Özel `init(from decoder: Decoder)` mimarisi sayesinde v1.0 kullanıcılarının mevcut JSON yedekleri hiçbir veri kaybı veya çökme olmadan v2.0 şemasına otomatik yükseltilir.
