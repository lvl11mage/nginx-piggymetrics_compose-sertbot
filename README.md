## Architecture

The following diagram shows the main PiggyMetrics services, their dependencies and communication flow.

<img width="1280" height="853" alt="photo_2026-07-09_15-17-09" src="https://github.com/user-attachments/assets/2e2591fc-672b-4685-bb63-f3ff306ad6ca" />


# Management Script

Для управления Docker Compose stack используется собственный Bash-скрипт:

```bash
./manage.sh
```

Скрипт является удобной оболочкой над `docker compose` и позволяет выполнять основные операции без необходимости запоминать Compose-команды.

Перед выполнением команд скрипт проверяет наличие Docker и доступность Docker Compose.

---

## Make script executable

После клонирования репозитория необходимо убедиться, что скрипт имеет права на выполнение:

```bash
chmod +x manage.sh
```

После этого команды можно выполнять напрямую:

```bash
./manage.sh start
```

---

## Start

Запустить весь PiggyMetrics stack:

```bash
./manage.sh start
```

Выполняется:

```bash
docker compose up -d
```

После запуска скрипт автоматически показывает состояние контейнеров:

```text
==================================================
 Состояние сервисов
==================================================
```

---

## Stop

Остановить все контейнеры:

```bash
./manage.sh stop
```

Используется:

```bash
docker compose stop
```

Контейнеры не удаляются и могут быть снова запущены командой:

```bash
./manage.sh start
```

---

## Restart

Перезапустить все сервисы:

```bash
./manage.sh restart
```

Используется:

```bash
docker compose restart
```

---

## Rebuild

Пересобрать Docker images и пересоздать контейнеры:

```bash
./manage.sh rebuild
```

Выполняется:

```bash
docker compose up -d --build --force-recreate
```

Эта команда используется после изменений в Dockerfile или исходном коде сервисов, когда требуется собрать новые Docker images.

---

## Status

Проверить состояние всех сервисов:

```bash
./manage.sh status
```

Аналогично:

```bash
docker compose ps
```

Пример:

```text
NAME                  STATUS
mongodb               Up
rabbitmq              Up
config                Up
registry              Up
auth_service          Up
account_service       Up
statistics_service    Up
notification_service  Up
gateway               Up
zipkin                Up
monitoring            Up
nginx                 Up
```

---

## Logs

Показать логи всех сервисов:

```bash
./manage.sh logs
```

Скрипт запускает:

```bash
docker compose logs -f
```

Для конкретного Compose service:

```bash
./manage.sh logs account-service
```

```bash
./manage.sh logs gateway
```

```bash
./manage.sh logs auth-service
```

```bash
./manage.sh logs registry
```

```bash
./manage.sh logs config
```

Важно: для этой команды используется **имя Compose service**, а не обязательно `container_name`.

Например:

```text
Compose service: account-service
Container name:  account_service
```

Поэтому:

```bash
./manage.sh logs account-service
```

а не:

```bash
./manage.sh logs account_service
```

---

# NGINX management

Для проверки конфигурации и перезапуска NGINX:

```bash
./manage.sh nginx
```

Скрипт выполняет:

```bash
docker compose exec nginx nginx -t
```

Если конфигурация корректна, затем выполняется:

```bash
docker compose restart nginx
```

Таким образом, после изменения:

```text
nginx/nginx.conf
nginx/conf.d/*
```

можно выполнить:

```bash
./manage.sh nginx
```

вместо ручного запуска нескольких Docker-команд.

---

# NGINX access restriction

NGINX дополнительно защищён ограничением доступа по публичному IP-адресу.

В конфигурации NGINX используется политика:

```nginx
deny all;
allow YOUR_PUBLIC_IP;
```

То есть **весь входящий HTTP/HTTPS-трафик по умолчанию запрещён**, а доступ разрешён только с указанного публичного IP-адреса.

Логика доступа:

```text
Internet
    │
    ▼
  NGINX
    │
    ├── YOUR_PUBLIC_IP ──► ALLOW
    │
    └── Other IPs ───────► DENY
```

Это означает, что даже при наличии доступного публичного HTTPS endpoint обратиться к приложению сможет только клиент с разрешённого IP.

Правило реализовано непосредственно в конфигурации NGINX:

```nginx
deny all;
allow YOUR_PUBLIC_IP;
```

> При изменении публичного IP необходимо обновить `allow` в конфигурации NGINX и применить изменения:

```bash
./manage.sh nginx
```

Перед перезапуском скрипт автоматически проверяет конфигурацию через:

```bash
docker compose exec nginx nginx -t
```

Если конфигурация содержит ошибку, NGINX не будет перезапущен.

---

# SSL / Certbot

Для проверки и продления Let's Encrypt сертификатов:

```bash
./manage.sh certbot
```

Скрипт выполняет:

```bash
docker compose run --rm certbot renew
```

После Certbot проверяется конфигурация NGINX:

```bash
docker compose exec nginx nginx -t
```

и NGINX перезапускается:

```bash
docker compose restart nginx
```

Полный workflow:

```text
manage.sh certbot
       │
       ▼
Certbot renew
       │
       ▼
NGINX configuration test
       │
       ▼
NGINX restart
```

---

# Down

Удалить контейнеры Compose:

```bash
./manage.sh down
```

Выполняется:

```bash
docker compose down
```

Контейнеры удаляются, но volumes не удаляются.

После этого проект можно снова запустить:

```bash
./manage.sh start
```

---

# Clean

Полностью очистить Compose resources:

```bash
./manage.sh clean
```

Команда запрашивает дополнительное подтверждение:

```text
Напиши DELETE для подтверждения:
```

Необходимо ввести:

```text
DELETE
```

После подтверждения выполняется:

```bash
docker compose down -v --remove-orphans
```

Удаляются контейнеры и обычные Compose volumes.

### MongoDB data

MongoDB volume в текущем проекте объявлен как external:

```yaml
volumes:
  mongodb_data:
    external: true
    name: myproject_mongodb_data
```

Поэтому `docker compose down -v` **не удаляет этот external volume автоматически**.

Проверить его наличие:

```bash
docker volume ls
```

Проверить информацию:

```bash
docker volume inspect myproject_mongodb_data
```

Это позволяет сохранить данные MongoDB даже после удаления Compose-контейнеров.

> Если необходимо действительно удалить MongoDB volume, это нужно делать отдельной командой Docker после дополнительной проверки, поскольку операция необратимо удалит persistent data.

---

# Help

Получить список доступных команд:

```bash
./manage.sh help
```

или:

```bash
./manage.sh --help
```

Без аргументов скрипт также показывает help:

```bash
./manage.sh
```

---

# Management commands

| Command                      | Description                                             |
| ---------------------------- | ------------------------------------------------------- |
| `./manage.sh start`          | Запустить весь stack                                    |
| `./manage.sh stop`           | Остановить контейнеры                                   |
| `./manage.sh restart`        | Перезапустить контейнеры                                |
| `./manage.sh rebuild`        | Пересобрать images и пересоздать контейнеры             |
| `./manage.sh status`         | Показать состояние сервисов                             |
| `./manage.sh logs`           | Показать логи всех сервисов                             |
| `./manage.sh logs <service>` | Показать логи конкретного Compose service               |
| `./manage.sh nginx`          | Проверить конфигурацию и перезапустить NGINX            |
| `./manage.sh certbot`        | Запустить renewal Let's Encrypt и перезапустить NGINX   |
| `./manage.sh down`           | Удалить Compose containers                              |
| `./manage.sh clean`          | Удалить Compose containers, volumes и orphan containers |
| `./manage.sh help`           | Показать справку                                        |

---

# Typical workflow

### First deployment

```bash
chmod +x manage.sh
./manage.sh start
```

Проверить состояние:

```bash
./manage.sh status
```

Посмотреть логи:

```bash
./manage.sh logs
```

---

### After application changes

Если изменился код или Dockerfile:

```bash
./manage.sh rebuild
```

После сборки:

```bash
./manage.sh status
```

При необходимости посмотреть конкретный сервис:

```bash
./manage.sh logs account-service
```

---

### After NGINX configuration changes

```bash
./manage.sh nginx
```

Скрипт проверит конфигурацию NGINX и только после успешного `nginx -t` выполнит перезапуск.

---

### Certificate renewal

```bash
./manage.sh certbot
```

---

### Temporary shutdown

```bash
./manage.sh stop
```

Вернуть проект:

```bash
./manage.sh start
```

---

### Remove containers

```bash
./manage.sh down
```

Данные MongoDB при этом сохраняются в external volume.

---

# Why use manage.sh?

`manage.sh` предоставляет единый интерфейс управления проектом:

```text
                   manage.sh
                       │
        ┌──────────────┼──────────────┐
        │              │              │
        ▼              ▼              ▼
     Docker          NGINX         Certbot
     Compose
        │
        ▼
  PiggyMetrics
```

Вместо непосредственного выполнения большого количества Docker Compose команд основные операции выполняются через:

```bash
./manage.sh <command>
```

Это упрощает эксплуатацию проекта и снижает вероятность ошибки при ручном вводе команд.

Дополнительно NGINX выполняет роль внешнего security layer: весь доступ запрещён правилом `deny all`, а запросы разрешены только с настроенного публичного IP через `allow`.

Таким образом, архитектура внешнего доступа выглядит следующим образом:

```text
                    Internet
                       │
                       ▼
                  ┌─────────┐
                  │  NGINX  │
                  │ HTTPS   │
                  └────┬────┘
                       │
             ┌─────────┴─────────┐
             │                   │
      Allowed Public IP      Other IPs
             │                   │
             ▼                   ▼
          ALLOW                 DENY
             │
             ▼
          Gateway
             │
             ▼
       PiggyMetrics
```
