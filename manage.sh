#!/usr/bin/env bash

set -Eeuo pipefail

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$PROJECT_DIR"

COMPOSE="docker compose"

log() {
    echo
    echo "=================================================="
    echo " $1"
    echo "=================================================="
    echo
}

require_docker() {
    if ! command -v docker >/dev/null 2>&1; then
        echo "Ошибка: Docker не установлен."
        exit 1
    fi

    if ! docker compose version >/dev/null 2>&1; then
        echo "Ошибка: Docker Compose недоступен."
        exit 1
    fi
}

start() {
    log "Запуск PiggyMetrics"

    $COMPOSE up -d

    log "Состояние сервисов"
    $COMPOSE ps
}

stop() {
    log "Остановка PiggyMetrics"

    $COMPOSE stop

    log "Сервисы остановлены"
    $COMPOSE ps
}

restart() {
    log "Перезапуск PiggyMetrics"

    $COMPOSE restart

    log "Состояние сервисов"
    $COMPOSE ps
}

rebuild() {
    log "Пересборка и запуск PiggyMetrics"

    $COMPOSE up -d --build --force-recreate

    log "Состояние сервисов"
    $COMPOSE ps
}

down() {
    log "Удаление контейнеров PiggyMetrics"

    $COMPOSE down

    log "Контейнеры удалены"
}

status() {
    log "Состояние PiggyMetrics"

    $COMPOSE ps
}

logs() {
    if [[ $# -eq 0 ]]; then
        $COMPOSE logs -f
    else
        $COMPOSE logs -f "$1"
    fi
}

nginx() {
    log "Проверка Nginx"

    $COMPOSE exec nginx nginx -t

    log "Перезапуск Nginx"

    $COMPOSE restart nginx
}

certbot() {
    log "Продление сертификатов"

    $COMPOSE run --rm certbot renew

    log "Перезапуск Nginx после Certbot"

    $COMPOSE exec nginx nginx -t
    $COMPOSE restart nginx
}

clean() {
    echo
    echo "ВНИМАНИЕ!"
    echo "Эта команда удалит контейнеры и Docker volumes проекта."
    echo "В том числе mongodb_data и данные MongoDB."
    echo
    read -r -p "Напиши DELETE для подтверждения: " confirmation

    if [[ "$confirmation" != "DELETE" ]]; then
        echo "Отменено."
        exit 0
    fi

    log "Полное удаление PiggyMetrics"

    $COMPOSE down -v --remove-orphans

    log "Проект полностью удалён"
}

help() {
    cat <<EOF

PiggyMetrics management script

Использование:
  ./manage.sh start
      Запустить все сервисы

  ./manage.sh stop
      Остановить сервисы

  ./manage.sh restart
      Перезапустить сервисы

  ./manage.sh rebuild
      Пересобрать образы и пересоздать контейнеры

  ./manage.sh status
      Показать состояние сервисов

  ./manage.sh logs
      Показать логи всех сервисов

  ./manage.sh logs account-service
      Логи конкретного сервиса

  ./manage.sh nginx
      Проверить конфигурацию и перезапустить Nginx

  ./manage.sh certbot
      Проверить/продлить Let's Encrypt сертификат

  ./manage.sh down
      Удалить контейнеры и сети Compose
      Volumes НЕ удаляются

  ./manage.sh clean
      Полностью удалить проект вместе с volumes
      ВНИМАНИЕ: удалит данные MongoDB

EOF
}

main() {
    require_docker

    command="${1:-help}"
    shift || true

    case "$command" in
        start)
            start
            ;;
        stop)
            stop
            ;;
        restart)
            restart
            ;;
        rebuild)
            rebuild
            ;;
        down)
            down
            ;;
        clean)
            clean
            ;;
        status)
            status
            ;;
        logs)
            logs "$@"
            ;;
        nginx)
            nginx
            ;;
        certbot)
            certbot
            ;;
        help|-h|--help)
            help
            ;;
        *)
            echo "Неизвестная команда: $command"
            echo
            help
            exit 1
            ;;
    esac
}

main "$@"
