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
echo "Başarısız giriş sayısı: $(log_fail_counts)" | tee rapor.txt

echo "" | tee -a rapor.txt
echo "Not: conversation failed satırlarında kullanıcı adı olmadığı için listede görünmez" | tee -a rapor.txt
echo "====SAAT | KULLANICI====" | tee -a rapor.txt
log_fails | grep "for \[" | awk -F'[][]' '{print substr($1,1,19) " | " $2}' | sort | tee -a rapor.txt
