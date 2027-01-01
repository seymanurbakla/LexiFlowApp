# 03 — v2.0 Release Notes & User Acceptance Testing (UAT) Plan

**Project:** LexiFlowApp v2.0  
**Release Version:** 2.0.0  
**Minimum Target:** iOS / iPadOS 16.0  

---

## 1. v2.0 Sürüm Notları (Release Notes)

### Faz 1: YDS Odaklı Veri Modeli & Leitner/SM-2 Aralıklı Tekrar Motoru (`SRSEngine`)
- **`Word` & `WordCategory` Modeli:** Kelime türleri (`verb`, `noun`, `adjective`, `adverb`, `phrasalVerb`, `conjunction`, `preposition`), eş anlamlılar (`synonyms`), eşdizimler (`collocation`) ve SRS alanları (`masteryLevel`, `nextReviewDate`, `wrongCount`, `isLeech`) eklendi.
- **Geriye Dönük JSON Uyumluluğu:** v1.0 yedeklerinin kesintisiz yüklenmesi için özel `init(from decoder: Decoder)` yazıldı.
- **Akıllı Aralıklı Tekrar (`SRSEngine`):** Sağa swipe ile +1, +3, +7, +14, +30 gün dinamik tekrar planlaması; sola swipe ile seviye sıfırlama, hata sayacı artışı ve `getDueWords` ile yanlış sayısına göre önceliklendirilmiş günlük tekrar destesi oluşturuldu.
- **Çift Katmanlı Kalıcılık:** `FileManager` (`StorageManager`) ve `UserDefaults` senkronizasyonu ile uygulama kapatılıp açıldığında SRS ilerlemelerinin korunması sağlandı.

### Faz 2: Çok Modlu YDS Sınav Merkezi (`YDSQuizView` & `QuizGenerator`)
- **Bağlamsal Boşluk Doldurma (`Cloze Test`):** Örnek cümledeki hedef kelimeyi düzenli/düzensiz çekim ekleriyle (`-ed`, `-ing`, `-s`, `-ly`, *brought about* vb.) yakalayıp `"________"` ile maskeleyen ve aynı `WordCategory` içerisinden çeldirici üreten motor eklendi.
- **Eş Anlamlı Eşleştirme (`Synonym Match`):** YDS Restatement/Synonym sorularını simüle eden eş anlamlı test modu eklendi.
- **Anlık Çözüm Kartı & Yanlışları Tekrar Çözme:** Her sorudan sonra detaylı YDS açıklaması ve test sonunda `QuizSummaryView` üzerinden yalnızca yanlış yapılan kelimeleri tekrar çözme özelliği eklendi.

### Faz 3: Çoklu Duyu Deneyimi & Öğrenme Analitiği (`SpeechService` & `ProgressAnalyticsView`)
- **Çift Aksanlı TTS (`SpeechService`):** Amerikan (`en-US`) ve İngiliz (`en-GB`) aksan seçimi, `0.45` akademik konuşma hızı, sessiz modda (`AVAudioSession.Category.playback`) çalışma ve tekrar basıldığında durdurma (`stopSpeaking`) eklendi.
- **Dokunsal Geri Bildirim (Haptics):** Kart kaydırma (`UIImpactFeedbackGenerator`) ve şık işaretleme (`UINotificationFeedbackGenerator`) titreşimleri eklendi.
- **Swift Charts Öğrenme Analitiği (`ProgressAnalyticsView`):** SRS Hakimiyet Dağılımı grafiği, kategori bazlı hakimiyet/hata oranı bar grafiği, odak önerisi ve İnatçı Kelimeler (*Leech Words*) tek dokunuşla kurtarma kartı eklendi.

---

## 2. Kullanıcı Kabul Testi (UAT — User Acceptance Testing) Senaryoları

| Test ID | İlgili US | Test Senaryosu | Test Adımları | Beklenen Sonuç (Expected Result) | Durum |
| :--- | :---: | :--- | :--- | :--- | :---: |
| **UAT-01** | US-01 | Eski JSON Yedeği Yükleme (Backward Compatibility) | 1. İçinde `partOfSpeech`, `synonyms`, `masteryLevel` olmayan v1.0 JSON dosyasını içe aktar.<br>2. Set detayını aç. | Uygulama çökmez; eksik alanlar varsayılan değerlerle (`Noun`, `masteryLevel: 0`, `wrongCount: 0`) yüklenir. | ✅ PASS |
| **UAT-02** | US-01 | Flashcard Üzerinde YDS Rozetlerinin Gösterimi | 1. *YDS Essential Vocabulary* setini aç.<br>2. Flashcards moduna gir ve kartın ön/arka yüzünü incele. | Üstte kelime türü rozeti (`VERB` vb.) ve 5'li SRS seviye noktası, ortada `Collocation` ve `≈ Synonyms` kapsülleri görünür. | ✅ PASS |
| **UAT-03** | US-02 | SRS Sağa Swipe (Biliyorum) Seviye ve Tarih Artışı | 1. Seviyesi 0 olan bir kartı sağa kaydır.<br>2. Kartın yeni seviyesini ve tekrar tarihini kontrol et. | `masteryLevel` 1 olur, `nextReviewDate` +1 gün ileriye taşınır, hafif titreşim (Haptic) hissedilir. | ✅ PASS |
| **UAT-04** | US-02 | SRS Sola Swipe (Bilmiyorum) & Leech Tespiti | 1. Bir kartı 3 kez yanlış yap (sola kaydır veya testte yanlış işaretle).<br>2. Kartı ve Analiz ekranını kontrol et. | `masteryLevel` 0'a düşer, `wrongCount = 3` olur, `isLeech = true` ile kırmızı `Leech` rozeti görünür. | ✅ PASS |
| **UAT-05** | US-03 | Cloze Test Çekim Eki Maskeleme & Fallback | 1. `YDS Test` sekmesinde `Boşluk Doldurma` modunu seç.<br>2. Çekimli kelime içeren cümleyi ve örnek cümlesi boş olan kelimeyi gözlemle. | Çekimli kelime `"________"` olarak vurgulanır; örnek cümlesi olmayan kelime otomatik olarak `.meaning` sorusuna dönüşür. | ✅ PASS |
| **UAT-06** | US-04 | Synonym Match & Yanlışları Tekrar Çöz | 1. `Eş Anlam` modunda testi tamamla ve en az 1 soruyu yanlış yanıtla.<br>2. Sonuç ekranında `"Yanlışları Tekrar Çöz"` butonuna bas. | Sonuç ekranında başarı yüzdesi ve yanlış kelimeler listelenir; butona basınca sadece yanlış kelimelerle yeni test başlar. | ✅ PASS |
| **UAT-07** | US-05 | US/UK Aksan Seçimi ve Sesli Okuma Durdurma | 1. Flashcard ekranında sağ üstten aksanı `UK (en-GB)` yap.<br>2. Hoparlör ikonuna bas, okuma sürerken tekrar bas. | Cihaz sessizde olsa bile `0.45` hızda İngiliz aksanıyla okur; ikinci dokunuşta okuma anında durur. | ✅ PASS |
| **UAT-08** | US-06 | Swift Charts Analitik & Responsive iPad/iPhone Görünümü | 1. `Analiz` sekmesini hem iPhone hem iPad simülatöründe aç.<br>2. Hakimiyet ve Kategori grafiklerini incele. | Grafikler taşma olmadan (responsive grid) çizilir; en zayıf kategori önerisi ve Leech aksiyon butonları çalışır. | ✅ PASS |
