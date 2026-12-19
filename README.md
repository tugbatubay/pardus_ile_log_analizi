# pardus_ile_log_analizi
BLM0365 Linux Araçları ve Kabuk Programlama dersi 2026-2027 Güz dönemi projesi
Pardus üzerinde çalışan, Bash ile yazdığım bir log analiz aracıdır. `auth.log` veya `syslog` dosyasını inceler, başarısız girişleri, en çok deneme yapan IP'leri ve en sık hataları bulup rapor dosyasına yazar. GUI, TUI ve CLI olmak üzere üç kipte çalışır.
## Özellikler

- Analiz edilecek log dosyasını seçme--> (`auth.log`, `syslog`)
- Başarısız giriş sayısı ve kullanıcı listesi
- En çok deneme yapan IP adresleri
- En sık görülen hata mesajları
- Tarih aralığına ve anahtar kelimeye göre süzme
- Özet raporun dosyaya yazılması (`rapor.txt`)
- Cron ile her gün 09:00'da otomatik çalışma (ekleme ve kaldırma şeklinde)
- Yapılan işlemlerin ve hataların çalışma kaydına yazılması (`calisma_kaydi.txt`)


## Bağımlılıklar

Araç için şu programlar gerekli:

- **bash:** betiğin kendisi, Pardus'ta hazır gelir.
- **whiptail:** TUI kipi için.
- **zenity:** GUI kipi için.
- **cron:** otomatik çalışma için.
- **grep, sed, awk:** log süzme için, Pardus'ta hazır gelir.

Eksik olanlar şu komutla kurulabilir:

    sudo apt install whiptail zenity cron


## Kurulum

Kurulum şu şekilde:

1. Depoyu indir:

```bash
git clone https://github.com/tugbatubay/pardus_ile_log_analizi.git
cd pardus_ile_log_analizi
```

2. Bağımlılıkları kur (eğer eksik varsa):

```bash
sudo apt install whiptail zenity cron
```

3. Betiği çalıştırılabilir yap:

```bash
chmod +x log_analizi.sh
```

4. Çalıştır. Log dosyalarını okumak için root yetkisi gerekir:

```bash
sudo ./log_analizi.sh
```
Ve kurulum bu şekilde tamamlanır.


## Kullanım

Parametre vermezsen menü açılır. İstersen kipi parametreyle de seçebilirsin:

- `sudo ./log_analizi.sh` : menüyü açar.
- `sudo ./log_analizi.sh --cli` : soru sormadan çalışır, cron bunu kullanır. `--rapor` ile aynıdır.
- `sudo ./log_analizi.sh --tui` : soruları mavi ekranda (whiptail) sorar.
- `sudo -E ./log_analizi.sh --gui` : soruları pencerede (zenity) sorar.
- `sudo ./log_analizi.sh --cron-ekle` : her gün 09:00'da otomatik çalışmayı açar.
- `sudo ./log_analizi.sh --cron-kaldir` : otomatik çalışmayı kapatır.
- `./log_analizi.sh --yardim` : yardım metnini gösterir.

CLI kipinde süzmeyi parametrelerle yaparsın. Örnek:

    sudo ./log_analizi.sh --cli --log /var/log/syslog --baslangic 2026-12-01 --bitis 2026-12-31 --anahtar sudo

Bu komut syslog dosyasında 1-31 Aralık arasındaki `sudo` geçen satırları inceler.


## Ayar Dosyası
Kendi ayarlarımız için:

`log_analizi.conf` dosyasından okunur:

```bash
LOG_DOSYASI=/var/log/auth.log
RAPOR_DOSYASI=rapor.txt
KAYIT_DOSYASI=calisma_kaydi.txt
ILK_N=5
```

- `LOG_DOSYASI`: varsayılan log dosyası
- `RAPOR_DOSYASI`: raporun yazılacağı dosya
- `KAYIT_DOSYASI`: çalışma kaydı dosyası
- `ILK_N`: listelerde gösterilecek satır sayısı

## Çıktılar

- `rapor.txt`: özet rapor
- `calisma_kaydi.txt`: tarihli işlem ve hata kaydı


## Zorunlu Özellikler Tablosu

Satır numaraları log_analizi.sh dosyasındandır.

| No | Özellik | Kodda nerede |
|---|---|---|
| 1 | Üç çalışma kipi (GUI, TUI, CLI), parametreyle seçilir | Parametreleri okuyan kısım satır 97, menü satır 125 |
| 2 | Cron ile zamanlama (ekleme ve kaldırma) | Ekleme satır 129, kaldırma satır 149 |
| 3 | Günlük (log) tutma, >> ve 2>> | >> ilk kullanım satır 38, 2>> ilk kullanım satır 138 |
| 4 | Fonksiyonlar (en az 3) | kayit_yaz satır 37, hata_cik satır 41, filtrele satır 239, log_fails satır 278, log_top_ips satır 286 |
| 5 | if, case ve döngü | if satır 10, case satır 96, while satır 95, for satır 175 |
| 6 | Dizi | loglar dizisi satır 29 |
| 7 | Pipe zinciri (en az 3 komut) | satır 287 |
| 8 | Düzenli ifade | grep -oE satır 287, sed -E satır 291, awk satır 301 |
| 9 | Ayarlar | Ayar dosyası log_analizi.conf, okunduğu satır 11 |
| 10 | Hata kontrolü | hata_cik satır 41, yetki kontrolü satır 113, bağımlılık kontrolü satır 69, tarih kontrolü satır 77 |


## Ekran Görüntüleri

CLI kipi:

![CLI kipi](ekran_goruntuleri/cli.png)

TUI kipi (whiptail):

![TUI kipi](ekran_goruntuleri/tui.png)

GUI kipi (zenity):

![GUI kipi](ekran_goruntuleri/gui.png)

Cron ile zamanlama:

![Cron](ekran_goruntuleri/cron.png)

Yardım ekranı:

![Yardım](ekran_goruntuleri/yardım.png)


## Tanıtım Videosu

[YouTube'da izle](https://youtu.be/x5vJYIUtYvs)
