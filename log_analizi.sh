#!/bin/bash
#Log Analizi ve Raporlama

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

log_file="$LOG_DOSYASI"
kayit_dosyasi="$KAYIT_DOSYASI"
loglar=("/var/log/auth.log" "/var/log/syslog")

secim=""
baslangic=""
bitis=""
anahtar=""

# ---------- PARAMETRELERİ OKU ----------
while [ $# -gt 0 ]; do
    case "$1" in
        --cli|--rapor) secim="0" ;;
        --cron-ekle) secim="4" ;;
        --cron-kaldir) secim="5" ;;
        --tui) secim="2" ;;
        --gui) secim="3" ;;
        --log) log_file="$2"; shift ;;
        --baslangic) baslangic="$2"; shift ;;
        --bitis) bitis="$2"; shift ;;
        --anahtar) anahtar="$2"; shift ;;
        *) echo "Bilinmeyen seçenek: $1"; exit 1 ;;
    esac
    shift
done

# ---------- ÇALIŞMA KAYDI ----------
kayit_yaz(){
    echo "$(date '+%Y-%m-%d %H:%M:%S') | $1" >> "$kayit_dosyasi"
}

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

# ---------- CRON ----------
if [ "$secim" = "4" ]; then
    klasor=$(cd "$(dirname "$0")" && pwd)
    satir="0 9 * * * cd $klasor && ./log_analizi.sh --cli"

    if crontab -l 2>/dev/null | grep -q "log_analizi.sh"; then
        echo "Otomatik çalışma zaten açık"
    else
        (crontab -l 2>/dev/null; echo "$satir") | crontab -
        echo "Otomatik çalışma açıldı, her gün 09:00'da çalışacak"
        kayit_yaz "Cron satırı eklendi"
    fi
    exit 0
fi
if [ "$secim" = "5" ]; then
    if crontab -l 2>/dev/null | grep -q "log_analizi.sh"; then
        crontab -l 2>/dev/null | grep -v "log_analizi.sh" | crontab -
        echo "Otomatik çalışma kapatıldı"
        kayit_yaz "Cron satırı kaldırıldı"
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
    log_no=$(whiptail --menu "Hangi log dosyası?" 15 60 2 "0" "${loglar[0]}" "1" "${loglar[1]}" 3>&1 1>&2 2>&3)
    if [ -n "$log_no" ]; then
        log_file="${loglar[$log_no]}"
    fi
    baslangic=$(whiptail --inputbox "Başlangıç tarihi (YYYY-AA-GG, boş olabilir):" 10 60 3>&1 1>&2 2>&3)
    bitis=$(whiptail --inputbox "Bitiş tarihi (YYYY-AA-GG, boş olabilir):" 10 60 3>&1 1>&2 2>&3)
    anahtar=$(whiptail --inputbox "Anahtar kelime (boş olabilir):" 10 60 3>&1 1>&2 2>&3)
;;
3)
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

# ---------- DOSYA KONTROLÜ ----------
if [ ! -f "$log_file" ]; then
    echo "Dosya Bulunamadı"
    kayit_yaz "HATA: dosya bulunamadı ($log_file)"
    exit 1
fi

if [ ! -r "$log_file" ]; then
    echo "Dosya okunamadı.Sudo ile tekrar çalıştırmayı deneyin"
    kayit_yaz "HATA: dosya okunamadı ($log_file)"
    exit 1
fi

# ---------- SÜZME ----------
kayit_yaz "Analiz başladı | dosya: $log_file | başlangıç: ${baslangic:-yok} | bitiş: ${bitis:-yok} | anahtar: ${anahtar:-yok}"
cp "$log_file" gecici.log

if [ -n "$baslangic" ]; then
    awk -v b="$baslangic" 'substr($1,1,10) >= b' gecici.log > gecici2.log
    mv gecici2.log gecici.log
fi

if [ -n "$bitis" ]; then
    awk -v e="$bitis" 'substr($1,1,10) <= e' gecici.log > gecici2.log
    mv gecici2.log gecici.log
fi

if [ -n "$anahtar" ]; then
    grep -i "$anahtar" gecici.log > gecici2.log
    mv gecici2.log gecici.log
fi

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
echo "Başarısız giriş sayısı: $(log_fail_counts)" | tee "$RAPOR_DOSYASI"

echo "" | tee -a "$RAPOR_DOSYASI"
echo "Not: conversation failed satırlarında kullanıcı adı olmadığı için listede görünmez" | tee -a "$RAPOR_DOSYASI"
echo "====SAAT | KULLANICI====" | tee -a "$RAPOR_DOSYASI"
log_fails | grep "for \[" | awk -F'[][]' '{print substr($1,1,19) " | " $2}' | sort | tee -a "$RAPOR_DOSYASI"

echo "" | tee -a "$RAPOR_DOSYASI"
echo "====EN ÇOK DENEME YAPAN IP'LER====" | tee -a "$RAPOR_DOSYASI"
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
