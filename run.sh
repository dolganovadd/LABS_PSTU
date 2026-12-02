#!/bin/bash
# Запускает poll.sh и bpftrace одновременно на 10 секунд

echo "=== Запуск poll.sh и bpftrace параллельно ==="
echo "Длительность: 10 секунд"
echo ""

# Запускаем poll.sh в фоне, перенаправляем вывод в poll_result.txt
/home/dianad/lab2/poll.sh > /home/dianad/lab2/poll_result.txt &
POLL_PID=$!

# Запускаем bpftrace
echo "--- bpftrace (считает fork в ядре) ---"
sudo bpftrace -e 'tracepoint:sched:sched_process_fork { @count = count(); } interval:s:10 { exit(); }'

# Ждём завершения poll.sh
wait $POLL_PID

echo ""
echo "=== Результаты poll.sh ==="
cat /home/dianad/lab2/poll_result.txt
