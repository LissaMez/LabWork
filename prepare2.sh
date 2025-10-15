#!/bin/bash

BASE_DIR="/mnt/vdisk"
LOG_DIR="$BASE_DIR/log"
BACKUP_DIR="$BASE_DIR/backup"
SCRIPT_PATH="./backup.sh"


#echo "$BASE_DIR"
#echo "$LOG_DIR"
#echo "$BACKUP_DIR"

f_clear()
{

echo "f_clear function"

}


f_filesgen()
{

local log_files_dir="$1"

echo "Создаём лог-файлы ... "

#echo "$(du -sh "$log_files_dir" | awk '{print $1}')"


for  ((i=1;i<13;i++))
do

dd if=/dev/zero of="$log_files_dir/file_$i.log" bs=1M count="$((30 + $RANDOM % 50))" status=none
touch -d "$i days ago" "$log_files_dir/file_$i.log"
done


#echo "Создано "$(find "$log_files_dir" -type f | wc -l)" файлов, суммарным объемом $(du -sBM "$log_files_dir" | awk '{print $1}')"


}




echo "Подготавливаем окружение для автоматического тестирования..."


if [ ! -d "$LOG_DIR" ]; then

echo "Создаем виртуальный каталог ... "
dd if=/dev/zero of=/tmp/virtual_disk.img bs=1M count=1024
sudo mkfs.ext4 /tmp/virtual_disk.img
sudo mkdir  "$BASE_DIR"
sudo mount -o loop /tmp/virtual_disk.img "$BASE_DIR"
sudo chmod -R 777 "$BASE_DIR"

fi


rm -rf "$LOG_DIR"

if [ ! -d "$LOG_DIR" ]; then
	mkdir "$LOG_DIR" 
#echo "tttt"
f_filesgen "$LOG_DIR"

fi

echo "=====Запускаем тест №1====="

"$SCRIPT_PATH" "$LOG_DIR" "$BACKUP_DIR" 60

sleep 1
echo "=====Запускаем тест №2====="

"$SCRIPT_PATH" "$LOG_DIR" "$BACKUP_DIR" $(df "$LOG_DIR" | awk 'NR==2 {print $5}' | sed 's/%//')

sleep 1
echo "=====Запускаем тест №3====="

"$SCRIPT_PATH" "$LOG_DIR" "$BACKUP_DIR" $(($(df "$LOG_DIR" | awk 'NR==2 {print $5}' | sed 's/%//')-3))



sleep 1
echo "=====Запускаем тест №4====="

"$SCRIPT_PATH" "$LOG_DIR" "$BACKUP_DIR" 60


sleep 1
echo "=====Запускаем тест №5====="

"$SCRIPT_PATH" 

