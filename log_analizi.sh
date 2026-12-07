#!/bin/bash
#Log Analizi ve Raporlama

echo "Log analizi uygulaması çalışıyor"

log_fails(){
     grep -E "auth could not identify password|conversation failed" "$log_file"

}
log_fail_counts(){
       log_fails | wc -l

}
echo "Başarısız giriş sayısı: $(log_fail_counts)"
