#!/bin/bash
# Скрипт опрашивает ps каждые 0.1 секунды в течение 10 секунд
# и считает уникальные пользовательские процессы (без kernel threads)

DURATION=10
INTERVAL=0.1
TEMP_FILE=$(mktemp)
END_TIME=$(( $(date +%s) + DURATION ))

echo "Запуск polling на ${DURATION} секунд..."

while [ "$(date +%s)" -lt "$END_TIME" ]; do
    # ps -eo comm выводит только имена процессов
    # grep -v '^\[' отфильтровывает kernel threads (они в скобках)
    # grep -v 'ps$' и grep -v 'grep' убирают сам скрипт и grep
    ps -eo comm --no-headers 2>/dev/null | \
        grep -v '^\[' | \
        grep -v '^ps$' | \
        grep -v '^grep$' | \
        sort -u >> "$TEMP_FILE"
    sleep "$INTERVAL"
done

# Считаем уникальные имена процессов
UNIQUE=$(sort -u "$TEMP_FILE" | wc -l)
TOTAL_LINES=$(wc -l < "$TEMP_FILE")

echo "=== Результаты polling (ps) ==="
echo "Всего зафиксировано записей: $TOTAL_LINES"
echo "Уникальных процессов (без kernel threads): $UNIQUE"
echo "Список уникальных процессов:"
sort -u "$TEMP_FILE"

rm -f "$TEMP_FILE"
