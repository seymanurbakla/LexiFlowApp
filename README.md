# LexiFlow

YDS ve YÖKDİL adayları için iPhone ve Android'de çalışan sade bir kelime uygulaması.

> Hazır YDS kelimelerinden setini kur, cümle içinde öğren, günü gelince tekrar et.

Hobi projesi ve aynı zamanda iş analizi portföyü. Uygulama henüz mağazalarda değil.

| Kartın arkası | Test açıklaması | Günlük sınır |
| :---: | :---: | :---: |
| <img src="docs/images/kart-arkasi.png" width="220" alt="Kartın arkasında anlam, eş anlamlılar, kalıp ve örnek cümle"> | <img src="docs/images/test-aciklamasi.png" width="220" alt="Testte cevaptan sonra çıkan açıklama"> | <img src="docs/images/gunluk-sinir.png" width="220" alt="Bugünün yeni kelimeleri bitti ekranı ve 5 kelime daha butonu"> |

## Dört sekme, dört soru

| Sekme | Cevapladığı soru |
| :--- | :--- |
| **Setlerim** | Bugün ne çalışacağım? |
| **YDS Kelimeleri** | Yeni kelimeyi nereden bulurum? |
| **Test** | Ne kadar biliyorum? |
| **İlerleme** | Ne durumdayım? |

## Neler yapabilirsin?

- **Hazır YDS kelimeleri:** Temel, Orta ve İleri seviyede toplam 300 kelime. Setin tamamını ya da yalnızca seçtiklerini ekleyebilirsin.
- **Kendi setin:** Kelimeyi, anlamını, eş anlamlılarını, kalıbını ve örnek cümlesini kendin yazabilirsin. Kelime hazır listede varsa boş alanlar tek dokunuşla dolar.
- **Kartla çalışma:** Kartı çevir, biliyorsan sağa, bilmiyorsan sola kaydır. Kelimeyi ve cümleyi Amerikan veya İngiliz aksanıyla dinleyebilirsin.
- **İki soru türüyle test:** Boşluk doldurma ve eş anlam. Cümlesi veya eş anlamlısı olmayan kelimede Türkçe anlam verilir, İngilizcesi sorulur. Her cevaptan sonra tüm şıkların anlamı ve kısa bir açıklama çıkar. Hazır kelimeler testte karttakinden farklı bir cümleyle sorulur. Önceki sorulara dönüp ne işaretlediğine bakabilirsin. Yarım kalan test kaldığı yerden devam eder.
- **Cümledeki kelimeye dokun:** Boşluk doldurmada bilmediğin kelimeye dokununca anlamı açılır. İstersen kelimeyi testten çıkmadan setine eklersin.
- **Öbek öbek çeviri:** Kartın arkasında ve cevaptan sonra cümle parça parça, sonra bütün olarak çevrilir.
- **Türlere göre doğruluk:** Hangi kelime türünde zorlandığını, kaç soruya dayandığıyla birlikte gösterir.
- **Günlük yeni kelime sınırı:** 5, 10 veya 20. Günü gelen tekrarlar bu sınıra girmez. İstersen "Bütün set" ile setin tamamını sınırsız çalışabilirsin.
- **Zor kelimeler:** 3 veya daha çok kez yanlış yaptığın kelimeleri ayrıca çalışabilirsin.
- **Yedekleme:** Setlerini dosya olarak dışa ve içe aktarabilirsin.

Arayüz Türkçe ve İngilizce. Hesap gerekmez, setlerin telefonunda durur.

## Tekrar nasıl çalışır?

Uygulama sabit aralıklı **Leitner** yöntemini kullanır. Günü gelen bir kelimeyi bilirsen seviyesi bir artar ve sonraki tekrarı uzaklaşır:

| Seviye | 1 | 2 | 3 | 4 | 5 |
| :--- | :---: | :---: | :---: | :---: | :---: |
| **Sonraki tekrar** | 1 gün | 3 gün | 7 gün | 14 gün | 30 gün |

- Günü gelmeden verilen doğru cevap seviyeyi değiştirmez.
- Yanlış cevap seviyeyi her zaman sıfırlar.

## Kelimeler nasıl seçildi?

Kelimeler, ÖSYM'nin yayımladığı 30 YDS kitapçığında (2013–2026) kaç sınavda geçtikleri sayılarak belirlendi, sonra bu sayımdan seçildi. Kitapçıklardan soru veya cümle alınmadı, örnek cümleler bu uygulama için yazıldı. Sayım sonuçları [`docs/yds-kelime-sayimi.csv`](docs/yds-kelime-sayimi.csv), listeler [`docs/yds-ilk-60-kelime.md`](docs/yds-ilk-60-kelime.md), [`docs/yds-ikinci-60-kelime.md`](docs/yds-ikinci-60-kelime.md), [`docs/yds-ucuncu-60-kelime.md`](docs/yds-ucuncu-60-kelime.md) ve [`docs/yds-son-120-kelime.md`](docs/yds-son-120-kelime.md) içinde.

Bu uygulamanın ÖSYM ile bağlantısı yoktur. Seviyeler için *CEFR-J Wordlist 1.5* (Yukio Tono, Tokyo University of Foreign Studies) kullanıldı.

## Kurulum

Flutter 3.50.4 gerekir. iPhone için Xcode (iOS 16 ve üzeri), Android için Android SDK da kurulu olmalı.

```bash
git clone https://github.com/seymanurbakla/LexiFlowApp.git
cd LexiFlowApp/app
flutter run
```

Testler:

```bash
flutter analyze
flutter test
```

Yapay zekâyla örnek cümle üretmek isteğe bağlıdır ve kendi anahtarını gerektirir. Ayrıntısı [`app/README.md`](app/README.md) içinde.

## Proje yapısı

```text
LexiFlowApp/
├── app/                     # Asıl uygulama (Flutter, iPhone ve Android)
│   ├── assets/              # Hazır YDS kelimeleri
│   ├── lib/                 # Model, saklama, tekrar ve test mantığı
│   │   └── screens/         # Ekranlar
│   └── test/                # Otomatik testler
├── docs/                    # İş analizi dokümanları ve kelime sayımı
├── LexiFlowApp.swiftpm/     # İlk sürüm (SwiftUI, yalnızca iOS), referans
├── Tests/                   # İlk sürümün birim testleri
└── Config/                  # İlk sürümün API anahtarı şablonu
```

## Ne kadar denendi?

- 101 otomatik test geçiyor (2 Ocak 2027).
- iPhone 17 simülatöründe (iOS 26.2) ve Android 16 emülatöründe denendi.
- Gerçek telefonda denendi, sesli okuma çalışıyor (2 Ocak 2027). Yapay zekâ cümlesi henüz denenmedi.

## İş analizi dokümanları

1. [Gap analizi ve karşılaştırma](docs/01_GAP_ANALYSIS.md)
2. [Ürün gereksinimleri ve kullanıcı hikâyeleri](docs/02_PRD_AND_USER_STORIES.md)
3. [Sürüm notları ve kullanıcı kabul testi planı](docs/03_TEST_AND_RELEASE_NOTES.md)

Bu üç doküman ilk SwiftUI sürümü için yazıldı ve henüz güncellenmedi. "SM-2" geçen yerlerde uygulama aslında yukarıdaki Leitner yöntemini kullanır. Kabul testlerindeki "PASS" sonuçları da yeniden doğrulanacak.

## Sırada ne var?

- Kabul testlerini gerçek telefonlarda yapmak.
- Dokümanları kullanıcı araştırmasının sonuçlarıyla güncellemek.
