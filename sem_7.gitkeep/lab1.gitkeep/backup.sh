#!/bin/bash
# Стандартный PATH нужен в том числе для запуска через cron.
PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin
umask 077

fail() {
    echo "Ошибка: $*" >&2
    exit 1
}

# Перевод IPv4 в целое число с проверкой октетов.
ip_to_int() {
    local ip="$1"
    local a b c d part
    [[ "$ip" =~ ^[0-9]{1,3}(\.[0-9]{1,3}){3}$ ]] || return 1
    IFS=. read -r a b c d <<< "$ip"
    for part in "$a" "$b" "$c" "$d"; do
        (( 10#$part <= 255 )) || return 1
    done
    echo "$(( (10#$a << 24) | (10#$b << 16) | (10#$c << 8) | 10#$d ))"
}

# Обратный перевод: целое число в IPv4.
int_to_ip() {
    local value="$1"
    printf '%d.%d.%d.%d\n' \
        "$(( (value >> 24) & 255 ))" \
        "$(( (value >> 16) & 255 ))" \
        "$(( (value >> 8) & 255 ))" \
        "$(( value & 255 ))"
}

# Допустимы два варианта аргументов.
if [[ $# -eq 2 && "$2" == */* ]]; then
    dir="$1"
    ip="${2%/*}"
    prefix="${2##*/}"
    [[ "$prefix" =~ ^[0-9]{1,2}$ ]] ||
        fail "Некорректная длина маски"
    prefix=$((10#$prefix))
    (( prefix <= 32 )) || fail "Маска должна быть от 0 до 32"
    mask=$(( (0xFFFFFFFF << (32 - prefix)) & 0xFFFFFFFF ))
elif [[ $# -eq 3 ]]; then
    dir="$1"
    ip="$2"
    mask=$(ip_to_int "$3") || fail "Некорректная маска"
    # У правильной маски сначала идут единицы, затем нули.
    inverse=$(( (~mask) & 0xFFFFFFFF ))
    (( (inverse & (inverse + 1)) == 0 )) ||
        fail "Маска должна содержать непрерывную последовательность единиц"
else
    echo "Использование:"
    echo "  $0 /абсолютный/каталог IP/префикс"
    echo "  $0 /абсолютный/каталог IP маска"
    exit 1
fi

[[ "$dir" == /* ]] || fail "Путь должен быть абсолютным"
[[ -d "$dir" ]] || fail "Указанный путь не является каталогом"

ip_number=$(ip_to_int "$ip") || fail "Некорректный IP-адрес"
network=$(( ip_number & mask ))
broadcast=$(( network | ((~mask) & 0xFFFFFFFF) ))

# В обычных подсетях исключаем адрес сети и broadcast.
# Для /31 проверяем оба адреса, для /32 — единственный.
if (( broadcast - network > 1 )); then
    first=$((network + 1))
    last=$((broadcast - 1))
else
    first=$network
    last=$broadcast
fi

config="$HOME/.config/backup.env"
[[ -r "$config" ]] || fail "Не найден файл $config"
source "$config"
[[ -n "${FTP_USER:-}" && -n "${FTP_PASS:-}" ]] ||
    fail "Не заданы FTP_USER и FTP_PASS"

# Удаляем завершающий слеш и получаем имя каталога.
dir=$(realpath -- "$dir") || fail "Не удалось определить путь"
name=$(basename -- "$dir")
# Безопасное имя файла, пригодное для FTP URL.
name=$(printf '%s' "$name" | LC_ALL=C tr -c 'A-Za-z0-9._-' '_')
[[ -n "$name" ]] || name="root"

temp_dir=$(mktemp -d) || fail "Не удалось создать временный каталог"
trap 'rm -rf -- "$temp_dir"' EXIT
trap 'exit 130' INT
trap 'exit 143' TERM

archive="$temp_dir/${name}_$(date +%Y-%m-%d_%H-%M-%S)_$$.tar.gz"
# Архивируем содержимое каталога без полного родительского пути.
tar -czf "$archive" -C "$dir" . ||
    fail "Не удалось создать архив"

echo "Создан архив: $(basename -- "$archive")"
echo "Диапазон: $(int_to_ip "$first") — $(int_to_ip "$last")"

for (( address=first; address<=last; address++ )); do
    server=$(int_to_ip "$address")
    echo "Проверка FTP: $server"
    if curl --silent --show-error \
        --noproxy '*' \
        --connect-timeout 3 \
        --max-time 60 \
        --user "$FTP_USER:$FTP_PASS" \
        --upload-file "$archive" \
        "ftp://$server/upload/$(basename -- "$archive")"
    then
        echo "Успешно: архив отправлен на $server"
        exit 0
    fi
done

echo "Ошибка: ни на один FTP-сервер загрузить архив не удалось" >&2
exit 2
