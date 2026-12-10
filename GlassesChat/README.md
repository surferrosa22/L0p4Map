# Glasses Chat

Meta Ray-Ban Display gözlüklerinden Claude ile sesli konuşmak için iki ayrı uygulama.
Biri yeter; Mac'iniz yoksa web uygulamasını kullanın.

| | Web uygulaması (`web/`) | iPhone uygulaması (`GlassesChat/`) |
| --- | --- | --- |
| Nerede çalışır | Doğrudan gözlükte | Telefonda, gözlüğe bağlanır |
| Mac ve Xcode | Gerekmez | Gerekir |
| Soru sorma | Kutuyu seçip konuşursunuz, ya da "Hey Meta" ile | Sürekli dinler, eller serbest |
| Durum | Tarayıcıda sahte API ile denendi, gözlükte denenmedi | Derlenmedi, gözlükte denenmedi |

## Web uygulaması

Tek dosyadır (`web/index.html`), derleme adımı yoktur.

- **Soru:** alttaki kutuyu seçip onaylayınca gözlüğün sesli/el yazısı giriş ekranı açılır;
  söylediğiniz metin Claude'a gider.
- **Cevap:** ekranda akarak görünür ve gözlük destekliyorsa sesli okunur.
- **"Hey Meta":** gözlükte WebMCP açıksa, uygulama öndeyken "Hey Meta, Claude'a sor: …"
  diyebilirsiniz; cevabı Meta AI okur. WebMCP varsayılan olarak kapalıdır ve Geliştirici
  Modu'ndan açılır.

### Kurulum

1. Dosyayı herkese açık bir HTTPS adresinde yayınlayın. Bu depo için en kolayı GitHub Pages:
   depo ayarlarında *Settings > Pages > Deploy from a branch*, bu dalı ve `/ (root)`
   klasörünü seçin. Adres şöyle olur:
   `https://<kullanıcı>.github.io/L0p4Map/GlassesChat/web/`
2. Telefonda Meta AI uygulamasında gözlük için Geliştirici Modu'nu açın.
3. Meta AI'de *Devices > Display Glasses settings > App connections > Web apps > Add a web app*
   yolunu izleyin. Adres olarak yayın adresinin sonuna API anahtarınızı ekleyerek girin:
   `https://<kullanıcı>.github.io/L0p4Map/GlassesChat/web/#key=sk-ant-...`
   İngilizce için sonuna `&lang=en-US` ekleyin.

Anahtar `#` işaretinden sonra geldiği için yayın sunucusuna gönderilmez; uygulama onu
gözlüğün tarayıcı deposuna kaydeder ve yalnızca Claude API'ye yollar. Yine de adresi Meta AI
uygulamasına yazdığınız için anahtar orada kayıtlı kalır. Bu anahtara harcama sınırı koyun ve
adresi kimseyle paylaşmayın.

Bilgisayarda denemek için dosyayı Chrome'da açın; ok tuşları gözlükteki yön hareketlerinin,
Enter ise seçmenin yerini tutar.

## iPhone uygulaması

Soruyu sesle sorarsınız; cevap hem sesli okunur hem de gözlüğün ekranında görünür, sonra
uygulama yeniden dinlemeye geçer.

> **Durum:** Kod, Meta'nın Wearables Device Access Toolkit 1.1.0 belgelerine ve örnek
> uygulamalarına göre yazıldı, ancak henüz derlenmedi ve gerçek gözlükte denenmedi.
> İlk derlemede küçük düzeltmeler gerekebilir.

### Nasıl çalışır

| Adım | Nerede olur |
| --- | --- |
| Konuşmayı yazıya çevirme | iPhone'da, Apple'ın konuşma tanıması ile (Türkçe ve İngilizce) |
| Mikrofon | Gözlük telefona Bluetooth kulaklık olarak bağlıysa gözlüğün mikrofonu, değilse telefonunki |
| Cevap | Claude API (`claude-opus-5-5`), doğrudan telefondan |
| Sesli okuma | iPhone'un yerleşik sesi, gözlüğün hoparlöründen |
| Ekran | Meta Wearables Device Access Toolkit ile gözlüğün ekranına kart |

Gözlükteki karta dokunmak: beklerken başlatır, dinlerken durdurur, konuşurken cevabı keser.

### Gerekenler

- Xcode 26.4 veya üstü yüklü bir Mac
- iOS 17.2 veya üstü bir iPhone, üzerinde Meta AI uygulaması ve eşleşmiş gözlük
- Meta AI uygulamasında gözlük için **Geliştirici Modu** açık
  (Ayarlar > Gözlüğünüz > Geliştirici Modu)
- Bir Anthropic API anahtarı (<https://platform.claude.com>); kullanım ücretlidir

### Kurulum

1. `GlassesChat.xcodeproj` dosyasını Xcode'da açın. Xcode, Meta'nın SDK paketini kendisi indirir.
2. **GlassesChat** hedefinde *Signing & Capabilities* altında kendi Team'inizi seçin ve
   *Bundle Identifier*'ı size özel bir değerle değiştirin (örn. `com.adiniz.GlassesChat`).
3. iPhone'u bağlayıp uygulamayı çalıştırın.
4. Uygulamada **Ayarlar**'ı (dişli simgesi) açın:
   - Claude API anahtarınızı girin.
   - **Gözlüğü Meta AI ile bağla**'ya dokunun ve Meta AI'de izin verin.
5. Ana ekranda **Başlat**'a dokunun, mikrofon ve konuşma tanıma izinlerini verin, konuşun.

Gözlük bağlı olmasa da uygulama telefonun mikrofonu ve ekranıyla çalışır; önce böyle deneyebilirsiniz.

### Bilinen sınırlar

- Konuşma tanıma telefonda çalışır ve internet ister.
- Uzun cevaplar ekrana sığmayabilir; Claude'dan kısa cevap vermesi istenir ve metin
  cümle cümle gösterilir.
- API anahtarı telefonun Anahtar Zinciri'nde saklanır. Uygulamayı başkalarına dağıtacaksanız
  anahtarı uygulamaya değil, kendi sunucunuza koymanız gerekir.
