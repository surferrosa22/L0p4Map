# Glasses Chat

Meta Ray-Ban Display gözlüklerinden Claude ile canlı sesli konuşmayı başlatmak için bir web başlatıcı
ve gözlüğe doğrudan bağlanan bir iPhone uygulaması.

| | Web başlatıcı (`web/`) | iPhone uygulaması (`GlassesChat/`) |
| --- | --- | --- |
| Nerede çalışır | Gözlüğün tarayıcısında başlar, `claude.ai` adresini açar | Telefonda, gözlüğe bağlanır |
| Mac ve Xcode | Gerekmez | Gerekir |
| Kimlik | Claude hesabınız | Anthropic API anahtarı |
| Durum | Tarayıcıda 600×600 denendi, gözlükte denenmedi | Derlenmedi, gözlükte denenmedi |

## Web başlatıcı

Tek dosyadır (`web/index.html`), derleme adımı yoktur; hiçbir API anahtarı istemez. İki düğme vardır:

- **Claude'u Aç:** `https://claude.ai/new` adresini gözlüğün tarayıcısında açar. Karşınızda normal
  Claude sohbeti olur. **Sohbet kutusunun sağ altındaki ses dalgası simgesi** canlı sesli modu
  başlatır: konuşursunuz, Claude sesli yanıtlar, sözünü kesebilirsiniz. Sesli mod tüm planlarda vardır.
- **Claude Code:** `https://claude.ai/code` adresini açar. Kodlama ve araç işleri için Claude Code
  oturumlarıdır; bir oturumdaki **Talk to Claude** (beş dikey çizgi) canlı sesli aramayı başlatır,
  **End call** bitirir. Bu arama beta aşamasındadır (Pro, Max, Ultra, Team).
- **Giriş / PIN:** İlk seferde Claude hesabınızla giriş yapmanız gerekir. Claude e-postanıza bir
  doğrulama kodu (PIN) yollar; kodu bir kez girince oturum gözlüğün tarayıcısında kalır.
- **Görüntü:** Bir şey göstermek için sohbetteki **+** menüsünden fotoğraf ekleyin. Gözlük kamerası
  ve mikrofonu için v131+ yazılım ve Doğrulanmış Geliştirici Modu gerekir.
- **Nasıl?:** uygulamanın içindeki kısa kullanım adımlarını gösterir.
- **Belirli bir Claude Code oturumuna doğrudan açmak:** Meta AI uygulamasına eklediğiniz adresin sonuna
  `#session=OTURUM_KİMLİĞİ` ekleyin (oturum kimliği `claude.ai/code/` sonrasındaki parçadır).
  Tam bağlantı için `#url=https://claude.ai/code/...` da kullanılabilir. Bağlantı gözlüğün
  tarayıcı deposunda saklanır; *Nasıl?* ekranındaki **Kayıtlı oturumu unut** düğmesi temizler.
- **İngilizce arayüz:** adresin sonuna `&lang=en-US` ekleyin.

Mac'te bir klasörü uzaktan yönetilebilir bir Claude Code oturumuna açmak için:

```bash
cd ~/projeniz
claude remote-control --name "Glasses"
```

Claude Code'un yazdırdığı bağlantıdaki oturum kimliğini `#session=` ile başlatıcıya verebilirsiniz
ya da doğrudan `claude.ai/code` üzerinden oturum listesinden seçebilirsiniz.

### Kurulum

1. Dosyayı herkese açık bir HTTPS adresinde yayınlayın. Bu depo için en kolayı GitHub Pages:
   depo ayarlarında *Settings > Pages > Deploy from a branch*, bu dalı ve `/ (root)`
   klasörünü seçin. Adres şöyle olur:
   `https://<kullanıcı>.github.io/L0p4Map/GlassesChat/web/`
2. Telefonda Meta AI uygulamasında gözlük için Geliştirici Modu'nu açın.
3. Meta AI'de *Devices > Display Glasses settings > App connections > Web apps > Add a web app*
   yolunu izleyin ve yayın adresini girin. Belirli bir Claude Code oturumuna doğrudan açmak
   isterseniz sonuna `#session=OTURUM_KİMLİĞİ` ekleyin.

Bilgisayarda denemek için dosyayı tarayıcıda açın; ok tuşları gözlükteki yön hareketlerinin,
Enter ise seçmenin yerini tutar. Başlatıcı gözlükte açıldıktan sonra Claude sekmesi gözlüğün
tarayıcısına geçer; geri dönmek için tarayıcının Geri hareketini kullanın.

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
