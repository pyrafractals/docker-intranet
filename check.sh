#!/bin/bash
#
# This is a script to check if lab dependencies are installed.

#COMMANDS_TO_BE_CHECKED=('docker' 'ip')
CHECK_PASSED=0
RED="\e[31m"
GREEN="\e[32m"
END="\e[0m"

#checkCommand(){
#	if command -v $1 &>/dev/null; then
#		echo -e "${GREEN}O $1 çalışıyor.${END}"
#		return 0
#	else
#		echo -e "${RED}X $1 sistemde yok.${END}"
#		return 1
#	fi
#}

#for i in "${COMMANDS_TO_BE_CHECKED[@]}"; do
#	checkCommand $i || CHECK_PASSED=1
#done

if ip -V &>/dev/null; then
 	echo -e "${GREEN}O ip komutu çalışıyor.${END}"
else
	echo -e "${RED}X ip komutu çalışmıyor.${END}" && CHECK_PASSED=1 
fi

if docker -v &>/dev/null; then
 	echo -e "${GREEN}O Docker çalışıyor.${END}"
else
	echo -e "${RED}X Docker çalışmıyor.${END}" && CHECK_PASSED=1 
fi

if docker compose version &>/dev/null; then
 	echo -e "${GREEN}O Docker Compose Plugini çalışıyor.${END}"
else
	echo -e "${RED}X Docker Compose Plugini yüklenmemiş.${END}" && CHECK_PASSED=1 
fi

if docker buildx version &>/dev/null; then
 	echo -e "${GREEN}O Docker Buildx Plugini çalışıyor.${END}"
else
	echo -e "${RED}X Docker Buildx Plugini çalışmıyor.${END}" && CHECK_PASSED=1 
fi

if [[ $CHECK_PASSED == "0" ]]; then
	echo -e "${GREEN}Program kontrolü sorunsuz bitti.
Dockerfile'ı build yapmaya geçebilirsiniz.${END}"
elif [[ $CHECK_PASSED == "1"  ]]; then
	echo -e "${RED}Program kontrolü sorunlar buldu.
Docker indirmemişseniz aşağıdaki linkten distronuz için indirme yöntemlerini görebilirsiniz.
https://docs.docker.com/engine/install/
Lütfen programların hepsinin inmiş ve çalışıyor olduğunu kontrol edin.${END}"
fi
