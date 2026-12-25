# Net Arama 3.0

Premium görünümlü, yerel SwiftUI tabanlı iPhone arama ve araştırma uygulaması.

## Özellikler

- Web, görsel, haber, video, alışveriş ve yer araması.
- Yakınımdaki yerler için isteğe bağlı, yalnızca kullanım sırasında konum izni; arama servisine ham GPS koordinatı yerine tersine çevrilmiş şehir/bölge adı gönderilir.
- Google, Bing, DuckDuckGo ve Yandex arama bağlantıları.
- Serper API ile yapılandırılmış sonuçlar, hızlı cevap ve bilgi kartları.
- Otomatik arama önerileri, sayfalama ve sonuç geçmişi.
- Görsel arama: fotoğraf/kamera seçimi, kırpma, Vision ile OCR/nesne/barkod algılama ve tersine görsel arama.
- Video içindeki yazıyı, benzer kareleri veya AI ile tarif edilen anları bulma.
- Kaydedilen bağlantılar, paylaşım ve görsel indirme.
- Açık/koyu görünüm, iPhone ekranlarına uyumlu SwiftUI bileşenleri.

## iOS derlemesi

GitHub Actions → Net Arama iOS IPA → Run workflow.

Başarılı derleme:
- Actions artifact: NetArama-iOS-IPA
- Güncel Release: net-arama-latest

Minimum iOS sürümü: iOS 15. Hedef mimari: arm64.

> Bu workflow imzasız IPA üretir. Gerçek iPhone'a yüklemek için IPA'yı ESign, SideStore veya benzeri bir sideload aracıyla kendi sertifikanla imzalaman gerekir. İmzasız IPA doğrudan yüklenemez.

## Güvenlik ve gizlilik

- Serper, Gemini ve OpenAI uyumlu sağlayıcı anahtarları iOS Keychain'de saklanır. Önceki sürümlerde UserDefaults'ta bulunan anahtarlar ilk açılışta Keychain'e taşınır ve eski kayıt silinir.
- Keychain kayıtları yalnızca bu cihaza bağlıdır ve ilk kilit açılışından sonra erişilebilir.
- App Transport Security genel olarak kapatılmaz; yalnızca yerel ağ adreslerine ATS istisnası tanınır. Uzak servislerde HTTPS kullanın.
- API anahtarlarını GitHub kaynak koduna veya issue'lara eklemeyin.

## API yapılandırması

Arama sonuçlarının yapılandırılmış şekilde uygulama içinde gösterilmesi için uygulama ayarlarından Serper API anahtarı girilmelidir. API anahtarını kaynak koda veya GitHub deposuna ekleme; uygulama ayarlarında cihazında tut.

AI destekli görsel/video özellikleri için desteklenen AI sağlayıcısını ayarlardan yapılandır. AI özellikleri ilgili sağlayıcı ve kota/erişim durumuna bağlıdır.

## Proje notları

Uygulama SwiftUI ve Apple framework'leriyle derlenir. Derleme kaynağı .github/workflows/NetArama.swift, uygulama bilgileri .github/workflows/NetArama-Info.plist ve ikon .github/workflows/NetArama-icon180.png dosyalarındadır.
