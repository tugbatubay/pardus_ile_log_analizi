#!/bin/bash
#Log Analizi ve Raporlama


log_file=/var/log/auth.log

echo "Log analizi uygulaması çalışıyor"

if [ ! -f "$log_file" ]; then
   echo "Dosya Bulunamadı"
   exit 1
fi 


if [ ! -r "$log_file" ]; then
   echo "Dosya okunamadı.Sudo ile tekrar çalıştırmayı deneyin"
   exit 1
fi 
  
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

