#!/bin/bash
#Log Analizi ve Raporlama

# Betiğin kendi klasörüne geç (cron başka klasörden çalıştırır)
cd "$(dirname "$0")" || exit 1

# ---------- AYARLAR ----------
ayar_dosyasi="log_analizi.conf"

if [ -f "$ayar_dosyasi" ]; then
    source "$ayar_dosyasi"
else
    echo "Uyarı: $ayar_dosyasi bulunamadı, varsayılan değerler kullanılıyor"
    LOG_DOSYASI=/var/log/auth.log
    RAPOR_DOSYASI=rapor.txt
    KAYIT_DOSYASI=calisma_kaydi.txt
    ILK_N=5
fi

# ILK_N sayı değilse 5 kullan
echo "$ILK_N" | grep -qE '^[0-9]+$'
if [ $? -ne 0 ]; then
    echo "Uyarı: ILK_N sayı olmalı, 5 kullanılıyor"
    ILK_N=5
fi

log_file="$LOG_DOSYASI"
kayit_dosyasi="$KAYIT_DOSYASI"
loglar=("/var/log/auth.log" "/var/log/syslog")

secim=""
baslangic=""
bitis=""
anahtar=""

# ---------- YARDIMCI FONKSİYONLAR ----------
kayit_yaz(){
    echo "$(date '+%Y-%m-%d %H:%M:%S') | $1" >> "$kayit_dosyasi"
}

hata_cik(){
    echo "Hata: $1"
    kayit_yaz "HATA: $1"
    exit 1
}

yardim(){
    echo "Kullanım: sudo ./log_analizi.sh [seçenekler]"
    echo "  --cli, --rapor          Soru sormadan çalış (cron için)"
    echo "  --tui                   Menülü ekran (whiptail)"
    echo "  --gui                   Pencere (zenity)"
    echo "  --log DOSYA             Analiz edilecek log dosyası"
    echo "  --baslangic YYYY-AA-GG  Başlangıç tarihi"
    echo "  --bitis YYYY-AA-GG      Bitiş tarihi"
    echo "  --anahtar KELIME        Anahtar kelime"
    echo "  --cron-ekle             Her gün 09:00 çalışmayı aç"
    echo "  --cron-kaldir           Otomatik çalışmayı kapat"
    echo "  --yardim                Bu yardım"
    echo "Parametre verilmezse menü açılır."
}

deger_kontrol(){
    # $1 parametrenin adı, $2 değeri
    if [ -z "$2" ]; then
        hata_cik "$1 parametresi için bir değer gerekli"
    fi
}

bagimlilik_kontrol(){
    # $1 programın adı, $2 kurulum için paket adı
    which "$1" > /dev/null 2>&1
    if [ $? -ne 0 ]; then
        hata_cik "$1 yüklü değil. Kurmak için: sudo apt install $2"
    fi
}

tarih_kontrol(){
    # $1 tarih, $2 hata mesajında görünecek ad
    if [ -z "$1" ]; then
        return 0
    fi

    echo "$1" | grep -qE '^[0-9]{4}-[0-9]{2}-[0-9]{2}$'
    bicim=$?

    date -d "$1" +%F > /dev/null 2>&1
    gecerli=$?

    if [ $bicim -ne 0 ] || [ $gecerli -ne 0 ]; then
        hata_cik "$2 geçersiz ($1). Biçim YYYY-AA-GG olmalı, örnek: 2026-12-31"
    fi
}

# ---------- PARAMETRELERİ OKU ----------
while [ $# -gt 0 ]; do
    case "$1" in
        --cli|--rapor) secim="0" ;;
        --tui) secim="2" ;;
        --gui) secim="3" ;;
        --cron-ekle) secim="4" ;;
        --cron-kaldir) secim="5" ;;
        --log) deger_kontrol "$1" "$2"; log_file="$2"; shift ;;
        --baslangic) deger_kontrol "$1" "$2"; baslangic="$2"; shift ;;
        --bitis) deger_kontrol "$1" "$2"; bitis="$2"; shift ;;
        --anahtar) deger_kontrol "$1" "$2"; anahtar="$2"; shift ;;
        --yardim) yardim; exit 0 ;;
        *) echo "Bilinmeyen seçenek: $1"; yardim; exit 1 ;;
    esac
    shift
done

# ---------- YETKİ KONTROLÜ ----------
if [ "$(id -u)" -ne 0 ]; then
    echo "Hata: Bu araç root yetkisi gerektirir. Şöyle çalıştırın: sudo ./log_analizi.sh"
    exit 1
fi

# ---------- MENÜ (parametre verilmediyse) ----------
if [ -z "$secim" ]; then
    echo "1) Terminal (CLI)"
    echo "2) Menülü ekran (TUI)"
    echo "3) Pencere (GUI)"
    echo "4) Otomatik çalışmayı aç (her gün 09:00)"
    echo "5) Otomatik çalışmayı kapat"
    echo "Seçimin (1/2/3/4/5):"
    read secim
fi

# ---------- CRON EKLE ----------
if [ "$secim" = "4" ]; then
    bagimlilik_kontrol crontab cron
    klasor=$(pwd)
    satir="0 9 * * * cd $klasor && ./log_analizi.sh --cli"

    if crontab -l 2>/dev/null | grep -q "log_analizi.sh"; then
        echo "Otomatik çalışma zaten açık"
    else
        (crontab -l 2>/dev/null; echo "$satir") | crontab - 2>> "$kayit_dosyasi"
        if [ $? -eq 0 ]; then
            echo "Otomatik çalışma açıldı, her gün 09:00'da çalışacak"
            kayit_yaz "Cron satırı eklendi"
        else
            hata_cik "Cron satırı eklenemedi"
        fi
    fi
    exit 0
fi

# ---------- CRON KALDIR ----------
if [ "$secim" = "5" ]; then
    bagimlilik_kontrol crontab cron

    if crontab -l 2>/dev/null | grep -q "log_analizi.sh"; then
        crontab -l 2>/dev/null | grep -v "log_analizi.sh" | crontab - 2>> "$kayit_dosyasi"
        if [ $? -eq 0 ]; then
            echo "Otomatik çalışma kapatıldı"
            kayit_yaz "Cron satırı kaldırıldı"
        else
            hata_cik "Cron satırı kaldırılamadı"
        fi
    else
        echo "Otomatik çalışma zaten kapalı"
    fi
    exit 0
fi

# ---------- SORULAR ----------
case "$secim" in
0)
    :
;;
1)
    echo "Hangi log dosyası?"
    sira=1
    for log in "${loglar[@]}"; do
        echo "$sira) $log"
        sira=$((sira+1))
    done
    echo "Seçimin (boş bırakırsan ayar dosyasındaki log kullanılır):"
    read log_no
    if [ "$log_no" = "1" ]; then
        log_file="${loglar[0]}"
    elif [ "$log_no" = "2" ]; then
        log_file="${loglar[1]}"
    fi
    echo "Başlangıç tarihi (YYYY-AA-GG, boş bırakabilirsin):"
    read baslangic
    echo "Bitiş tarihi (YYYY-AA-GG, boş bırakabilirsin):"
    read bitis
    echo "Anahtar kelime (boş bırakabilirsin):"
    read anahtar
;;
2)
    bagimlilik_kontrol whiptail whiptail
    log_no=$(whiptail --menu "Hangi log dosyası?" 15 60 2 "0" "${loglar[0]}" "1" "${loglar[1]}" 3>&1 1>&2 2>&3)
    if [ -n "$log_no" ]; then
        log_file="${loglar[$log_no]}"
    fi
    baslangic=$(whiptail --inputbox "Başlangıç tarihi (YYYY-AA-GG, boş olabilir):" 10 60 3>&1 1>&2 2>&3)
    bitis=$(whiptail --inputbox "Bitiş tarihi (YYYY-AA-GG, boş olabilir):" 10 60 3>&1 1>&2 2>&3)
    anahtar=$(whiptail --inputbox "Anahtar kelime (boş olabilir):" 10 60 3>&1 1>&2 2>&3)
;;
3)
    bagimlilik_kontrol zenity zenity
    if [ -z "$DISPLAY" ]; then
        hata_cik "Grafik ekran bulunamadı. Şöyle deneyin: sudo -E ./log_analizi.sh --gui"
    fi
    secilen=$(zenity --list --title="Log Analiz" --text="Hangi log dosyası?" --column="Log dosyası" "${loglar[@]}")
    if [ -n "$secilen" ]; then
        log_file="$secilen"
    fi
    baslangic=$(zenity --entry --title="Log Analiz" --text="Başlangıç tarihi (YYYY-AA-GG, boş olabilir):")
    bitis=$(zenity --entry --title="Log Analiz" --text="Bitiş tarihi (YYYY-AA-GG, boş olabilir):")
    anahtar=$(zenity --entry --title="Log Analiz" --text="Anahtar kelime (boş olabilir):")
;;
*)
    echo "Hatalı seçim"
    exit 1
;;
esac

# ---------- GİRDİ KONTROLÜ ----------
tarih_kontrol "$baslangic" "Başlangıç tarihi"
tarih_kontrol "$bitis" "Bitiş tarihi"

if [ -n "$baslangic" ] && [ -n "$bitis" ] && [[ "$baslangic" > "$bitis" ]]; then
    hata_cik "Başlangıç tarihi ($baslangic) bitiş tarihinden ($bitis) sonra olamaz"
fi

if [ ! -f "$log_file" ]; then
    hata_cik "Dosya bulunamadı ($log_file)"
fi

if [ ! -r "$log_file" ]; then
    hata_cik "Dosya okunamadı ($log_file)"
fi

# ---------- SÜZME ----------
filtrele(){
    cp "$log_file" gecici.log 2>> "$kayit_dosyasi"
    if [ $? -ne 0 ]; then
        hata_cik "Log dosyası kopyalanamadı ($log_file)"
    fi

    if [ -n "$baslangic" ]; then
        awk -v b="$baslangic" 'substr($1,1,10) >= b' gecici.log > gecici2.log 2>> "$kayit_dosyasi"
        if [ $? -ne 0 ]; then
            hata_cik "Başlangıç tarihine göre süzme başarısız"
        fi
        mv gecici2.log gecici.log
    fi

    if [ -n "$bitis" ]; then
        awk -v e="$bitis" 'substr($1,1,10) <= e' gecici.log > gecici2.log 2>> "$kayit_dosyasi"
        if [ $? -ne 0 ]; then
            hata_cik "Bitiş tarihine göre süzme başarısız"
        fi
        mv gecici2.log gecici.log
    fi

    if [ -n "$anahtar" ]; then
        grep -i -- "$anahtar" gecici.log > gecici2.log 2>> "$kayit_dosyasi"
        durum=$?
        # grep: 0 = bulundu, 1 = bulunamadı (hata değil), 2 = gerçek hata
        if [ "$durum" -gt 1 ]; then
            hata_cik "Anahtar kelimeye göre süzme başarısız"
        fi
        mv gecici2.log gecici.log
    fi
}

kayit_yaz "Analiz başladı | dosya: $log_file | başlangıç: ${baslangic:-yok} | bitiş: ${bitis:-yok} | anahtar: ${anahtar:-yok}"
analiz_log="$log_file"
filtrele
log_file=gecici.log

# ---------- ANALİZ FONKSİYONLARI ----------
log_fails(){
    grep -E "auth could not identify password|conversation failed" "$log_file"
}

log_fail_counts(){
    log_fails | wc -l
}

log_top_ips(){
    grep "Failed password" "$log_file" | grep -oE "[0-9]{1,3}(\.[0-9]{1,3}){3}" | sort | uniq -c | sort -rn | head -n "$ILK_N"
}

log_top_errors(){
    grep -iE "fail|error|invalid" "$log_file" | sed -E 's/^[^ ]+ [^ ]+ [^:]+: //; s/ for .*//' | sort | uniq -c | sort -rn | head -n "$ILK_N"
}

# ---------- RAPOR ----------
echo "Analiz edilen dosya: $analiz_log | Başlangıç: ${baslangic:-yok} | Bitiş: ${bitis:-yok} | Anahtar: ${anahtar:-yok}" | tee "$RAPOR_DOSYASI"
echo "Başarısız giriş sayısı: $(log_fail_counts)" | tee -a "$RAPOR_DOSYASI"

echo "" | tee -a "$RAPOR_DOSYASI"
echo "Not: conversation failed satırlarında kullanıcı adı olmadığı için listede görünmez" | tee -a "$RAPOR_DOSYASI"
echo "====SAAT | KULLANICI====" | tee -a "$RAPOR_DOSYASI"
log_fails | grep "for \[" | awk -F'[][]' '{print substr($1,1,19) " | " $2}' | sort | tee -a "$RAPOR_DOSYASI"

echo "" | tee -a "$RAPOR_DOSYASI"
echo "====EN ÇOK DENEME YAPAN IP'LER====" | tee -a "$RAPOR_DOSYASI"
echo "Not: Bu liste sadece SSH 'Failed password' denemelerini kapsar" | tee -a "$RAPOR_DOSYASI"
log_top_ips | tee -a "$RAPOR_DOSYASI"
echo "" | tee -a "$RAPOR_DOSYASI"

echo "====EN SIK HATA MESAJLARI====" | tee -a "$RAPOR_DOSYASI"
log_top_errors | tee -a "$RAPOR_DOSYASI"

kayit_yaz "Analiz bitti | başarısız giriş sayısı: $(log_fail_counts) | rapor: $RAPOR_DOSYASI"
rm -f gecici.log gecici2.log

# ---------- RAPORU PENCEREDE GÖSTER ----------
if [ "$secim" = "2" ]; then
    whiptail --textbox "$RAPOR_DOSYASI" 25 80
elif [ "$secim" = "3" ]; then
    zenity --text-info --title="Rapor" --filename="$RAPOR_DOSYASI" --width=700 --height=500
fi
