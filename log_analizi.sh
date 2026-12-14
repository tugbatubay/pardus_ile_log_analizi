#!/bin/bash
#Log Analizi ve Raporlama


log_file=/var/log/auth.log

kayit_dosyasi="calisma_kaydi.txt"

kayit_yaz(){
    echo "$(date '+%Y-%m-%d %H:%M:%S') | $1" >> "$kayit_dosyasi"
}



echo "1) Terminal (CLI)"
echo "2) Menülü ekran (TUI)"
echo "3) Pencere (GUI)"
echo "4) Otomatik çalışmayı aç (her gün 09:00)"
echo "Seçimin (1/2/3/4):"
read secim

if [ "$secim" = "4" ]; then
    klasor=$(pwd)
    satir="0 9 * * * cd $klasor && printf '1\n\n\n\n' | ./log_analizi.sh"

    if crontab -l 2>/dev/null | grep -q "log_analizi.sh"; then
        echo "Otomatik çalışma zaten açık"
    else
        (crontab -l 2>/dev/null; echo "$satir") | crontab -
        echo "Otomatik çalışma açıldı, her gün 09:00'da çalışacak"
        kayit_yaz "Cron satırı eklendi"
    fi
    exit 0
fi


if [ "$secim" = "1" ]; then
    echo "Başlangıç tarihi (YYYY-AA-GG, boş bırakabilirsin):"
    read baslangic
    echo "Bitiş tarihi (YYYY-AA-GG, boş bırakabilirsin):"
    read bitis
    echo "Anahtar kelime (boş bırakabilirsin):"
    read anahtar
elif [ "$secim" = "2" ]; then
    baslangic=$(whiptail --inputbox "Başlangıç tarihi (YYYY-AA-GG, boş olabilir):" 10 60 3>&1 1>&2 2>&3)
    bitis=$(whiptail --inputbox "Bitiş tarihi (YYYY-AA-GG, boş olabilir):" 10 60 3>&1 1>&2 2>&3)
    anahtar=$(whiptail --inputbox "Anahtar kelime (boş olabilir):" 10 60 3>&1 1>&2 2>&3)
elif [ "$secim" = "3" ]; then
    baslangic=$(zenity --entry --title="Log Analiz" --text="Başlangıç tarihi (YYYY-AA-GG, boş olabilir):")
    bitis=$(zenity --entry --title="Log Analiz" --text="Bitiş tarihi (YYYY-AA-GG, boş olabilir):")
    anahtar=$(zenity --entry --title="Log Analiz" --text="Anahtar kelime (boş olabilir):")
else
    echo "Hatalı seçim"
    exit 1
fi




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

  
log_fails(){
     grep -E "auth could not identify password|conversation failed" "$log_file"

}
log_fail_counts(){
       log_fails | wc -l

}

log_top_ips(){
    grep "Failed password" "$log_file" | grep -oE "[0-9]{1,3}(\.[0-9]{1,3}){3}" | sort |uniq -c | sort -rn | head -n5

}
log_top_errors(){
    grep -iE "fail|error|invalid" "$log_file" | sed -E 's/^[^ ]+ [^ ]+ [^:]+: //; s/ for .*//' | sort |uniq -c | sort -rn | head -n 5
}
echo "Başarısız giriş sayısı: $(log_fail_counts)" | tee rapor.txt

echo "" | tee -a rapor.txt
echo "Not: conversation failed satırlarında kullanıcı adı olmadığı için listede görünmez" | tee -a rapor.txt
echo "====SAAT | KULLANICI====" | tee -a rapor.txt
log_fails | grep "for \[" | awk -F'[][]' '{print substr($1,1,19) " | " $2}' | sort | tee -a rapor.txt

echo "" | tee -a rapor.txt
echo "====EN ÇOK DENEME YAPAN IP'LER====" | tee -a rapor.txt
log_top_ips | tee -a rapor.txt 
echo "" | tee -a rapor.txt

echo "====EN SIK HATA MESAJLARI====" | tee -a rapor.txt
log_top_errors | tee -a rapor.txt

kayit_yaz "Analiz bitti | başarısız giriş sayısı: $(log_fail_counts) | rapor: rapor.txt"
rm -f gecici.log gecici2.log

if [ "$secim" = "2" ]; then
    whiptail --textbox rapor.txt 25 80
elif [ "$secim" = "3" ]; then
    zenity --text-info --title="Rapor" --filename=rapor.txt --width=700 --height=500
fi
