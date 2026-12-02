# Лабораторная работа №3: eBPF метрики в Prometheus + Grafana
# Выполнила: Долганова Диана Евгеньевна ИКС-23-1Б
## Цель
Экспортировать счётчики eBPF (количество событий fork) в Prometheus и визуализировать их в Grafana.

## Архитектура
- bpftrace перехватывает tracepoint sched:sched_process_fork в ядре Linux
- Python-экспортер (ebpf_exporter.py) парсит вывод bpftrace и отдаёт метрики на порту 9100 в формате Prometheus
- Prometheus (Docker) собирает метрики каждые 5 секунд
- Grafana (Docker) визуализирует данные в дашборде

## Запуск
1. Запустить Docker-контейнеры:
   docker compose up -d
2. Запустить экспортер:
   sudo python3 ebpf_exporter.py
3. Открыть Grafana: http://localhost:3000 (admin/admin)
4. Добавить Data Source Prometheus: http://prometheus:9090
5. Создать дашборд с метрикой ebpf_fork_count_total

## Файлы
- ebpf_exporter.py — Python-экспортер eBPF метрик
- docker-compose.yml — конфигурация Prometheus и Grafana
- prometheus.yml — конфигурация scraping


## Результаты
Дашборд Grafana отображает количество событий fork в реальном времени. Пики на графике соответствуют моментам активной работы системы (запуск контейнеров, выполнение команд в терминале).
