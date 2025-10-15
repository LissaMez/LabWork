#!/bin/bash


# Функция для вывода справки
help() {
    echo "Использование: $0 <log_directory> <backup_directory> <threshold_percent>"
    echo " log_directory: Путь к каталогу с логами"
    echo " backup_directory: Путь к каталогу для архивации лог-файлов"
    echo " threshold_percent: Порог, %, для архивации (default: 70%)"
    echo "Пример: $0 /log /backup 70"
    exit 1
}

# Проверка аргументов
if [ $# -lt 1 ]; then
    help
fi

LOG_DIR="$1"
BACKUP_DIR="$2"
THRESHOLD=${3:-70}


# Проверка существования директории
if [ ! -d "$LOG_DIR" ]; then
    echo "Ошибка: Каталог $LOG_DIR не существует."
    exit 1
fi

# Создание backup директории если не существует
mkdir -p "$BACKUP_DIR"
# Функция для получения использования диска в процентах
get_disk_usage() {
    local dir="$1"
    df "$dir" | awk 'NR==2 {print $5}' | sed 's/%//'
}

# Функция для получения общего размера директории в байтах
get_dir_size() {
    local dir="$1"
    du -sb "$dir" 2>/dev/null | awk '{print $1}'
}

# Функция для архивации старых файлов
archive_old_files() {
    local log_dir="$1"
    local backup_dir="$2"
    local target_threshold="$3"
    
    local current_usage=$(get_disk_usage "$log_dir")
    local total_size=$(get_dir_size "$log_dir")
    local target_size=$((total_size * target_threshold / current_usage))
    local size_to_free=$((total_size - target_size))
    
    echo "Диск заполнен: ${current_usage}%"
    echo "Размер папки: $((total_size / 1024 / 1024)) MB"
    echo "Требуется освободить: $((size_to_free / 1024 / 1024)) MB"
    
    # Получаем список файлов отсортированный по дате изменения (старые первыми)
    local files_to_archive=()
    local freed_size=0
    
    while IFS= read -e file; do
      if [ -f "$file" ]; then
            local file_size=$(stat -c%s "$file" 2>/dev/null || echo 0)
            files_to_archive+=("$file")
            freed_size=$((freed_size + file_size))
            
            # Если освободили достаточно места, выходим
            if [ $freed_size -ge $size_to_free ]; then
	
              
break
            fi
        fi
    done < <(find "$log_dir" -type f -exec stat --format="%y %n" {} + | sort -n |cut -d ' ' -f4)

    
    if [ ${#files_to_archive[@]} -eq 0 ]; then
        echo "No files to archive"
        return 0
    fi
    
    # Создаем архив с timestamp
    local timestamp=$(date +%Y%m%d_%H%M%S)
    local archive_name="backup_${timestamp}.tar.gz"
    local archive_path="$backup_dir/$archive_name"
    
    echo "Архивируется ${#files_to_archive[@]} файлов в $archive_path"
    
    # Архивируем файлы
    tar -czf "$archive_path" "${files_to_archive[@]}" 2>/dev/null
  

 
    if [ $? -eq 0 ]; then
        # Удаляем заархивированные файлы
        for file in "${files_to_archive[@]}"; do
            rm -f "$file"
            # Удаляем пустые директории
            local parent_dir=$(dirname "$file")
            while [ "$parent_dir" != "$log_dir" ] && [ "$parent_dir" != "/" ]; do
                rmdir "$parent_dir" 2>/dev/null
                parent_dir=$(dirname "$parent_dir")
            done
        done
        
        local new_usage=$(get_disk_usage "$log_dir")
        echo "Файл архива создан: $archive_path"
        echo "Освобождено: $((freed_size / 1024 / 1024)) MB"
        echo "Диск заполнен на: ${new_usage}%"
    else
        echo "Ошибка:  Архив не создан. " 
        return 1
    fi
}

#Начало программы
echo "Проверка директории: $LOG_DIR"
echo "Порог: ${THRESHOLD}%"

CURRENT_USAGE=$(get_disk_usage "$LOG_DIR")
echo "Диск заполнен на: ${CURRENT_USAGE}%"

if [ "$CURRENT_USAGE" -ge "$THRESHOLD" ]; then
    echo "Порог превышен! Начинаю архивацию..."
    archive_old_files "$LOG_DIR" "$BACKUP_DIR" "$THRESHOLD"
else
    echo "Порог не достигнут. Архивация не требуется."
fi