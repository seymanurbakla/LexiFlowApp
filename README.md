# LexiFlowApp v2.0 — YDS & Academic Vocabulary Mastery Platform

![Platform](https://img.shields.io/badge/Platform-iOS%20%7C%20iPadOS%2016.0%2B-blue)
![Swift](https://img.shields.io/badge/Swift-5.8%2B-orange)
![Architecture](https://img.shields.io/badge/Architecture-MVVM%20%2B%20Services-indigo)
![Frameworks](https://img.shields.io/badge/Frameworks-SwiftUI%20%7C%20Swift%20Charts%20%7C%20AVFoundation-teal)

**LexiFlowApp**, akademik İngilizce sınavlarına (**YDS, YÖKDİL, e-YDS, TOEFL, IELTS**) hazırlanan adayların kelime öğrenme sürecini **Ebbinghaus Unutma Eğrisi** prensiplerine dayalı **Aralıklı Tekrar Motoru (Leitner / SM-2 SRS)**, **Çok Modlu YDS Sınav Simülatörü**, **Çoklu Duyu Deneyimi (US/UK TTS & Haptics)** ve **Swift Charts Öğrenme Analitiği** ile birleştiren modern bir iOS & iPadOS uygulamasıdır.

---

## 🚀 Ürün Dönüşüm Hikayesi (v1.0 As-Is $\rightarrow$ v2.0 To-Be)

Bir **İş Analizi ve Ürün Geliştirme (Product Ownership & Engineering)** çalışması olarak LexiFlowApp, basit bir kelime kartı uygulamasından bilimsel temelli bir sınav hazırlık platformuna 3 fazda dönüştürülmüştür:

| Faz | Odak Alanı | Temel Kazanımlar |
| :--- | :--- | :--- |
| **Faz 1** | **YDS Veri Modeli & SRS Motoru** | `WordCategory` (7 akademik tür), `synonyms`, `collocation`, Leitner/SM-2 tabanlı 5 seviyeli `SRSEngine` (+1, +3, +7, +14, +30 gün), `isLeech` (3+ hata) tespiti ve geriye dönük uyumlu JSON mimarisi. |
| **Faz 2** | **Çok Modlu YDS Sınav Merkezi** | Çekim eklerini (`-ed`, `-ing`, `-s`, düzensiz phrasal verb) yakalayıp maskeleyen **Cloze Test**, **Synonym Match (Restatement)** ve **Klasik Anlam** modları; aynı kelime türünden akıllı çeldirici üretimi. |
| **Faz 3** | **Çoklu Duyu & Öğrenme Analitiği** | Amerikan (`en-US`) / İngiliz (`en-GB`) aksanlı ve `0.45` akademik hızlı `SpeechService`, Haptic geri bildirimler, **Swift Charts** tabanlı hakimiyet ve kategori bazlı hata analitiği. |

---

## 🏗️ Sistem Mimarisi (System Architecture)

Proje **Swift Playgrounds App (`.swiftpm`)** formatında olup **MVVM (Model-View-ViewModel) + Domain Services** katmanlı mimarisiyle geliştirilmiştir:

```mermaid
flowchart TD
    subgraph Views["SwiftUI Views (iOS & iPadOS 16+)"]
        V1["StudySetListView & DetailView"]
        V2["FlashcardSessionView (3D Flip & Swipe)"]
        V3["YDSQuizView & QuizSummaryView"]
        V4["ProgressAnalyticsView (Swift Charts)"]
    end

    subgraph ViewModels["ViewModels (State & Persistence Coordination)"]
        VM1["StudySetStore & VocabularyViewModel"]
        VM2["FlashcardSessionViewModel"]
        VM3["QuizViewModel"]
        VM4["AnalyticsViewModel"]
    end

    subgraph Services["Domain Services & Managers"]
        S1["SRSEngine (Leitner / SM-2 Algorithm)"]
        S2["QuizGenerator (Cloze Regex & Synonym Engine)"]
        S3["SpeechService (AVSpeechSynthesizer US/UK)"]
        S4["StorageManager & AIManager (Gemini API)"]
    end

    subgraph Models["Domain Models"]
        M1["Word & WordCategory"]
        M2["StudySet"]
        M3["QuizQuestion & QuizMode"]
    end

    Views --> ViewModels
    ViewModels --> Services
    Services --> Models
```

---

## 📱 Temel Özellikler ve Ekran Akışları

### 1. YDS Odaklı Akıllı Kartlar (`FlashcardSessionView`)
- **Minimalist Bağlamsal Rozetler:** Kelime türü (`VERB`, `PHRASAL VERB`, `CONJUNCTION` vb.), eşdizim (`CollocationBadge`) ve eş anlamlılar (`SynonymsTagRow`) kart üzerinde görsel kalabalık yaratmadan sunulur.
- **Leitner / SM-2 Swipe Deneyimi:** Sağa kaydırma (*Biliyorum*) kelimenin seviyesini artırıp tekrar tarihini ileri taşırken, sola kaydırma (*Bilmiyorum*) seviyeyi sıfırlayıp hata sayacını artırır.
- **Çift Aksanlı Sesli Telaffuz (`SpeechService`):** Hem kelimenin hem de örnek cümlenin yanında yer alan hoparlör butonlarıyla `en-US` veya `en-GB` aksanında, sessiz modda dahi çalışan `0.45` hızında net telaffuz sunar.

### 2. Çok Modlu YDS Sınav Merkezi (`YDSQuizView`)
- **Boşluk Doldurma (`Cloze Test`):** Örnek cümledeki hedef kelimeyi çekim ekleriyle birlikte `"________"` olarak gizler ve aynı `WordCategory` içerisinden 3 çeldirici + 1 doğru şık üretir.
- **Eş Anlam (`Synonym Match`):** YDS *Restatement / Closest in Meaning* sorularına hazırlık için eş anlamlı kelime eşleştirmesi yapar.
- **Kategori Filtresi & Anlık Çözüm Özeti:** Yalnızca *Phrasal Verbs*, *Conjunctions* veya *Prepositions* üzerinde odaklanmış testler çözme ve her sorudan sonra detaylı YDS çözüm kartı görme imkânı sağlar.

### 3. Swift Charts ile Öğrenme Analitiği (`ProgressAnalyticsView`)
- **Hakimiyet Dağılımı Grafiği:** Kelime havuzunun kaçının **Yeni (Seviye 0)**, **Öğreniliyor (Seviye 1-3)** ve **Kalıcı Hafızada (Seviye 4-5)** olduğunu renk kodlu grafiklerle gösterir.
- **Kategori Bazlı Başarı & Hata Oranı:** Hangi kelime türünde daha çok hata yapıldığını yatay `BarMark` grafiğiyle analiz eder ve otomatik odak önerisi sunar.
- **İnatçı Kelime (Leech Words) Kurtarma Kartı:** 3+ kez hata yapılan kelimeleri listeler ve tek dokunuşla özel tekrar/test oturumu başlatır.

---

## 📂 Proje Dizin Yapısı

```text
LexiFlowApp/
├── Config/APIKey.swift.example    # API anahtarı şablonu
├── README.md
├── docs/
│   ├── 01_GAP_ANALYSIS.md            # As-Is vs To-Be Analizi, Benchmark & Ebbinghaus Gerekçesi
│   ├── 02_PRD_AND_USER_STORIES.md    # Fonksiyonel Gereksinimler, User Stories & Gherkin AC
│   └── 03_TEST_AND_RELEASE_NOTES.md  # v2.0 Sürüm Notları ve UAT Test Senaryoları
├── Tests/                            # Birim testleri (ayrı paket)
└── LexiFlowApp.swiftpm/              # Xcode ile açılacak paket
    ├── Package.swift
    └── App/
        ├── LexiFlowApp.swift             # Ana Uygulama & TabView Navigasyonu
        ├── Models/
        │   ├── Word.swift                # YDS & SRS Destekli Kelime Modeli + WordCategory
        │   ├── Flashcard.swift           # Geriye Dönük Uyumluluk (typealias Flashcard = Word)
        │   ├── StudySet.swift            # Çalışma Seti Modeli
        │   └── QuizQuestion.swift        # YDS Quiz Modları ve Soru Modeli
        ├── Services/
        │   ├── SRSEngine.swift           # Leitner / SM-2 Aralıklı Tekrar Motoru
        │   ├── QuizGenerator.swift       # Cloze Regex Maskeleme & Dinamik Soru Üretici
        │   └── SpeechService.swift       # AVSpeechSynthesizer US/UK TTS Servisi
        ├── Managers/
        │   ├── StorageManager.swift      # FileManager Tabanlı Güvenli JSON Saklama
        │   ├── StatsManager.swift        # Günlük Seri (Streak) Takibi
        │   ├── SpeechManager.swift       # SpeechService Köprü Yöneticisi
        │   └── AIManager.swift           # Gemini AI Örnek Cümle & Çeldirici Üretici
        ├── ViewModels/
        │   ├── StudySetStore.swift       # Ana Veri Deposu & UserDefaults/FileManager Kalıcılığı
        │   ├── VocabularyViewModel.swift # SRS & Kelime İlerleme ViewModel'i
        │   ├── FlashcardSessionViewModel.swift
        │   ├── QuizViewModel.swift       # Çok Modlu YDS Sınav ViewModel'i
        │   ├── AnalyticsViewModel.swift  # Swift Charts İstatistik ViewModel'i
        │   └── TestSessionViewModel.swift
        └── Views/
            ├── StudySetListView.swift
            ├── StudySetDetailView.swift
            ├── EditStudySetView.swift
            ├── FlashcardSessionView.swift
            ├── YDSQuizView.swift
            ├── ProgressAnalyticsView.swift
            ├── MixSetsSelectionView.swift
            ├── TestSessionView.swift
            ├── DataRecoveryView.swift    # Kayıtlı dosya okunamazsa açılan ekran
            └── StatsView.swift
```

---

## 📚 İş Analizi ve Ürün Dokümantasyonu (`docs/`)

Projenin uçtan uca iş analizi, gereksinim mühendisliği ve kabul testi dokümanlarına aşağıdaki bağlantılardan ulaşabilirsiniz:

1. 📄 **[01 — Gap Analysis & Benchmark Report](docs/01_GAP_ANALYSIS.md)**  
   *v1.0 (As-Is) ile v2.0 (To-Be) fark analizi, Ebbinghaus Unutma Eğrisi modeli ve global/yerel rakip karşılaştırması.*
2. 📋 **[02 — PRD & User Stories (Given/When/Then)](docs/02_PRD_AND_USER_STORIES.md)**  
   *Fonksiyonel gereksinimler, US-01'den US-06'ya kullanıcı hikayeleri ve Gherkin formatında kabul kriterleri.*
3. 🧪 **[03 — v2.0 Release Notes & UAT Test Plan](docs/03_TEST_AND_RELEASE_NOTES.md)**  
   *Faz 1–3 sürüm notları ve uçtan uca Kullanıcı Kabul Testi (UAT) senaryoları.*

---

## 🛠️ Kurulum ve Çalıştırma

1. Projeyi klonlayın ve klasöre gidin:
   ```bash
   git clone <repo-url>
   cd LexiFlowApp
   ```
2. `LexiFlowApp.swiftpm` paketini Xcode ile açın (`Package.swift` dosyasını tek başına açmayın):
   ```bash
   cp Config/APIKey.swift.example LexiFlowApp.swiftpm/App/Managers/APIKey.swift
   open -a Xcode LexiFlowApp.swiftpm
   ```
3. *(İsteğe Bağlı)* AI özelliklerini kullanmak için kopyaladığınız `APIKey.swift` dosyası içinde `APIConfig.geminiKey` alanına Google AI Studio (Gemini) API anahtarınızı ekleyin.
4. Hedef olarak herhangi bir **iPhone** veya **iPad (iOS 16.0+)** simülatörü seçip **`Cmd + R`** ile çalıştırın.
