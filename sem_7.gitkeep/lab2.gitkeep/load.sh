#!/bin/bash
# Создаёт короткоживущие процессы, чтобы ps их "пропустил"
# Запускать параллельно с poll.sh и bpftrace

echo "Запуск нагрузки на 10 секунд..."
END_TIME=$(( $(date +%s) + 10 ))

while [ "$(date +%s)" -lt "$END_TIME" ]; do
    # Создаём 5 короткоживущих процессов в цикле
    for i in {1..5}; do
        (echo test > /dev/null) &
    done
    sleep 0.05
done

wait
echo "Нагрузка завершена"
