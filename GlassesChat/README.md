# Glasses Chat

Meta Ray-Ban Display gözlüklerinden Claude ile sesli konuşmak için iPhone uygulaması.
Soruyu sesle sorarsınız; cevap hem sesli okunur hem de gözlüğün ekranında, okunan cümleyle
birlikte görünür. Uygulama, cevabı bitirince yeniden dinlemeye geçer.

L0p4Map'ten bağımsızdır; yalnızca aynı depoda durur.

> **Durum:** Kod, Meta'nın Wearables Device Access Toolkit 1.1.0 belgelerine ve örnek
> uygulamalarına göre yazıldı, ancak henüz derlenmedi ve gerçek gözlükte denenmedi.
> İlk derlemede küçük düzeltmeler gerekebilir.

## Nasıl çalışır

| Adım | Nerede olur |
| --- | --- |
| Konuşmayı yazıya çevirme | iPhone'da, Apple'ın konuşma tanıması ile (Türkçe ve İngilizce) |
| Mikrofon | Gözlük telefona Bluetooth kulaklık olarak bağlıysa gözlüğün mikrofonu, değilse telefonunki |
| Cevap | Claude API (`claude-opus-5-5`), doğrudan telefondan |
| Sesli okuma | iPhone'un yerleşik sesi, gözlüğün hoparlöründen |
| Ekran | Meta Wearables Device Access Toolkit ile gözlüğün ekranına kart |

Gözlükteki karta dokunmak: beklerken başlatır, dinlerken durdurur, konuşurken cevabı keser.

## Gerekenler

- Xcode 26.4 veya üstü yüklü bir Mac
- iOS 17.2 veya üstü bir iPhone, üzerinde Meta AI uygulaması ve eşleşmiş gözlük
- Meta AI uygulamasında gözlük için **Geliştirici Modu** açık
  (Ayarlar > Gözlüğünüz > Geliştirici Modu)
- Bir Anthropic API anahtarı (<https://platform.claude.com>); kullanım ücretlidir

## Kurulum

1. `GlassesChat.xcodeproj` dosyasını Xcode'da açın. Xcode, Meta'nın SDK paketini kendisi indirir.
2. **GlassesChat** hedefinde *Signing & Capabilities* altında kendi Team'inizi seçin ve
   *Bundle Identifier*'ı size özel bir değerle değiştirin (örn. `com.adiniz.GlassesChat`).
3. iPhone'u bağlayıp uygulamayı çalıştırın.
4. Uygulamada **Ayarlar**'ı (dişli simgesi) açın:
   - Claude API anahtarınızı girin.
   - **Gözlüğü Meta AI ile bağla**'ya dokunun ve Meta AI'de izin verin.
5. Ana ekranda **Başlat**'a dokunun, mikrofon ve konuşma tanıma izinlerini verin, konuşun.

Gözlük bağlı olmasa da uygulama telefonun mikrofonu ve ekranıyla çalışır; önce böyle deneyebilirsiniz.

## Bilinen sınırlar

- Konuşma tanıma telefonda çalışır ve internet ister.
- Uzun cevaplar ekrana sığmayabilir; Claude'dan kısa cevap vermesi istenir ve metin
  cümle cümle gösterilir.
- API anahtarı telefonun Anahtar Zinciri'nde saklanır. Uygulamayı başkalarına dağıtacaksanız
  anahtarı uygulamaya değil, kendi sunucunuza koymanız gerekir.
