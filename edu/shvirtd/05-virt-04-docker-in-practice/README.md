# SHVIRTD-38 · Практическое применение Docker

**Отчёт о практической работе, 25.12.2026.** [Задание](https://github.com/netology-code/virtd-homeworks/tree/shvirtd-1/05-virt-04-docker-in-practice). Задачи 1, 3, 4 и 6 выполнены на собственной учебной ВМ Yandex Cloud (Debian 13, amd64, 2 ГБ RAM; задача 3 — локальный loopback этой ВМ, не ПК). Собственный [fork](https://github.com/LeoTechPro/shvirtd-example-python), [коммит с пятью файлами](https://github.com/LeoTechPro/shvirtd-example-python/commit/1dfc03f702182666485000b17dc1bf0001d4ff75). В задаче 0 установлена Compose V2, но совместимая команда с дефисом также доступна (особенность пакета Debian, подробно ниже).

Нетология: [практическое задание](https://netology.ru/profile/program/shvirtd-38/lessons/699244/lesson_items/3737132).

## Задача 0 · Docker Compose V2

Фактические версии и устройство установки на учебной ВМ:
```text
Docker version 26.1.5+dfsg1, build a72d7cd
Docker Compose version 2.26.1-4
/usr/bin/docker-compose -> ../libexec/docker/cli-plugins/docker-compose
```
Compose V2 не ниже v2.24.x. В Debian 13 пакет `docker-compose` предоставляет плагин и символьную ссылку на тот же бинарник, а не отдельную Compose V1. `docker-compose --version` поэтому также возвращает v2.26.1-4; условие буквального отсутствия команды с дефисом не выполнено. Удалять системный пакет с нужным плагином не стал. [Предыдущая работа](../05-virt-03-docker-intro/README.md) выполнена в Ubuntu 24.04 WSL2, но её вывод не выдаётся за результат этого задания.

## Задача 1 · Сборка Python

Создан собственный [fork учебного проекта](https://github.com/LeoTechPro/shvirtd-example-python). В [коммите 1dfc03f](https://github.com/LeoTechPro/shvirtd-example-python/commit/1dfc03f702182666485000b17dc1bf0001d4ff75) добавлены ровно пять файлов, исходные файлы сохранены:
- [Dockerfile.python](Dockerfile.python) — multi-stage, Python 3.12-slim, COPY . ., CMD uvicorn;
- [compose.yaml](compose.yaml);
- [.dockerignore](.dockerignore);
- [.gitignore](.gitignore);
- [deploy.sh](deploy.sh).

Оригинальные файлы, включая LICENSE (MIT), main.py, proxy.yaml, каталоги nginx/haproxy и requirements.txt, остаются в fork. В upstream .env — учебные значения. Файл уже отслеживается Git, поэтому .gitignore сам по себе не предотвращает публикацию изменённого .env. Настраивать уникальные временные пароли только в локальной копии, до открытия порта наружу, не коммитить их и не использовать рабочие секреты.

```bash
sudo docker build -f Dockerfile.python -t shvirtd-python:netology-04-20261225 .
sudo docker image inspect shvirtd-python:netology-04-20261225 --format 'ImageID={{.Id}} CMD={{json .Config.Cmd}} bytes={{.Size}}'
```

Фактический результат (25.12.2026, учебная ВМ): сборка завершилась успешно.
```text
ImageID=sha256:6051084122c83b4ad6de90844c74a1d414f497a2fc12c5d6bf0fdc3856ad1b05 CMD=["uvicorn","main:app","--host","0.0.0.0","--port","5000"] bytes=280313086
imports OK
```
Дополнительный запуск контейнера без сети подтвердил импорт `fastapi`, `uvicorn`, `mysql.connector`.

[Фактический вывод сборки (текст)](evidence/task-1.txt) · [Визуальная выдержка вывода](evidence/task-1.png)

## Задача 3 · Docker Compose

Конфигурация использует include: proxy.yaml (сеть backend 172.20.0.0/24 уже определена там). Web: .5, MySQL: .10, DB_HOST=db (имя сервиса БД), секреты через существующий .env. Web и DB не публикуют свои порты. Трафик: Nginx 8090 → HAProxy → FastAPI → MySQL.

```bash
docker compose config --quiet
docker compose up -d --build
docker compose ps
curl -L http://127.0.0.1:8090
docker compose exec db mysql -uroot -p
```
В MySQL (пароль вводится интерактивно):
```sql
SHOW DATABASES;
USE virtd;
SHOW TABLES;
SELECT * FROM requests LIMIT 10;
```
При другом MYSQL_DATABASE подставить его фактическое имя. После проверок: docker compose down (без удаления volume).

Фактическая проверка 25.12.2026 на учебной ВМ в отдельном проекте `netology04_local_20261225`. Перед локальным тестом только в рабочей копии Nginx временно ограничен `listen 127.0.0.1:8090;`; локальные временные пароли не публиковались. Все четыре контейнера запущены, MySQL — `healthy`. После готовности web реальный ответ и строка MySQL совпали:
```text
"TIME: 2026-12-25 10:32:39, IP: 127.0.0.1"

Database
information_schema
mysql
performance_schema
sys
virtd
Tables_in_virtd
requests
id    request_date           request_ip
1     2026-12-25 10:32:39     127.0.0.1
```
Время показано в UTC (системное время учебной ВМ). Контейнеры и сеть проекта после теста остановлены и удалены командой `docker compose down`, без удаления тома. Приведён фрагмент фактического текстового вывода. [SQL и HTTP (текст)](evidence/task-3.txt) · [Визуальная выдержка вывода](evidence/task-3.png). Изображение является отрисованной выдержкой подлинного терминального вывода, не снимком экрана ОС.

## Задача 4 · Yandex Cloud

Использовать отдельную учебную ВМ 2 ГБ, в той же учебной среде, не рабочий VDS. Установить Docker Engine и Compose plugin официальным способом для выбранного Linux-дистрибутива. Перенести все пять файлов в свой fork. В каталоге с deploy.sh выполнить на ВМ с правами записи в /opt:

```bash
export FORK_URL='https://github.com/LeoTechPro/shvirtd-example-python.git'
bash deploy.sh
```
Перед подтверждением запуска изменить учебные пароли в .env в свежем clone; не раскрывать их в репозитории. Скрипт не перезаписывает существующий каталог. Разрешить 8090 только на время внешнего теста. Проверить внешний HTTP (например, [check-host](https://check-host.net/check-http)), повторить SQL из задачи 3, сохранить реальные скриншоты и ссылку на собственный fork. После проверки закрыть доступ, остановить собственный Compose-проект и учебную ВМ; не удалять существующие тома и ресурсы без проверки.

Фактическое выполнение: после повторного запуска той же учебной ВМ проверил её идентичность, отсутствие каталога `/opt/shvirtd-example-python` и занятых портов. Запустил точный `deploy.sh` из fork; он склонировал репозиторий в `/opt/shvirtd-example-python`, затем создал и запустил четыре контейнера с новыми временными паролями. MySQL `healthy`, адреса web `172.20.0.5`, db `172.20.0.10`. Получен внутренний HTTP-ответ; затем выполнен **внешний** GET с Windows-ПК на публичный IP учебной ВМ `http://[public-vm-IP]:8090/`:
```text
HTTP=200
TIME: 2026-12-25 11:14:59, IP: [redacted-client-IP]
```
До внешнего запроса был только локальный запрос `id=1` (11:14:54 UTC); после него новый SQL-ряд совпал по времени и IP с внешним ответом:
```text
id    request_date           request_ip
1     2026-12-25 11:14:54     127.0.0.1
2     2026-12-25 11:14:59     [redacted-client-IP]
```
Внешний IP клиента одинаково скрыт в публичных выдержках; исходные журналы сохранены без изменения. Публичный адрес ВМ также скрыт в публичном отчёте; точный адрес сохранён в частной квитанции проверки. После теста `docker compose down`, контейнеров 0, слушателей 8090 — 0; том сохранён. После завершения задачи 6 учебная ВМ остановлена. [HTTP и SQL (текст)](evidence/task-4.txt) · [Визуальная выдержка вывода](evidence/task-4.png).

## Задача 6 · Извлечение Terraform из образа

```bash
docker pull hashicorp/terraform:latest
dive hashicorp/terraform:latest    # определить слой с /bin/terraform
docker image save hashicorp/terraform:latest -o terraform-image.tar
mkdir -p terraform-extract
tar -xf terraform-image.tar -C terraform-extract
```
Открыть manifest.json в распакованном архиве; Layers перечислены от нижнего к верхнему. Найти tar слоя, в котором dive показывает файл bin/terraform. Проверить его через tar -tf; извлечь только нужный файл (при наличии префикса ./ использовать точное имя из листинга):
```bash
layer='terraform-extract/blobs/sha256/a5bd57a1e1648d9cc9a761a634354cade3bbfd4e8bc17e27b219b645bcc3685e'
member='bin/terraform'
tar -tf "$layer" | grep -E '^([.]/)?bin/terraform$'
tar -xOf "$layer" "$member" > terraform
chmod +x terraform
./terraform version
```
Фактическое выполнение 25.12.2026 на учебной Linux-ВМ (не Windows): официальный Dive v0.13.1 загружен в отдельный учебный каталог, контрольная сумма выпуска проверена. Выполнил `docker pull --platform linux/amd64 hashicorp/terraform:latest`, `docker image save` и `dive --source docker-archive --json dive.json terraform-image.tar`. Результаты:

- Образ `linux/amd64`, ID `sha256:6e99b12e8ae2043abc6d0c27b9080a41b19465bcdef2b32c4cab9352d0ba0704`.
- Digest `sha256:6d6999dfef9c3b8c2e2b34bd13cd8c5f856b17565933d505c62add4893891a0f`.
- Архив `terraform-image.tar`: 158365184 байт; SHA-256 `de7c36bea6b1afe29b88a5df37be21fae53ce41796d1e7daa921f54dc8f4c1c5`.
- Dive показал четыре слоя. Индекс 3, `COPY dist/linux/amd64/terraform /bin/terraform # buildkit`, digest `sha256:a5bd57a1e1648d9cc9a761a634354cade3bbfd4e8bc17e27b219b645bcc3685e`.
- Через Python `tarfile` сверил manifest/config и четыре SHA-256 слоёв с данными Docker/Dive, выбрал единственный обычный файл `bin/terraform` (129527970 байт) и извлёк его непосредственно из tar слоя, не используя `docker cp`. SHA-256 файла `1adb12a74e822f9e41db5716c1b07e361bd488aaf984d5bb6b315ec07b2b7525`.

```text
Terraform v1.17.3
on linux_amd64
```
[Фактический вывод Dive и извлечения (текст)](evidence/task-6.txt) · [Визуальная выдержка вывода](evidence/task-6.png).

Задачи 2 и 5 — необязательные, не заявляю их выполненными. 

## Готовность к отправке
- [x] Конфигурации и воспроизводимый план подготовлены по исходникам учебного проекта.
- [x] Собственный fork и его пять добавленных файлов подтверждены.
- [x] Фактическая сборка Python и локальный тест HTTP/SQL подтверждены.
- [ ] Полное выполнение условия задачи 0 (Compose v2 есть, совместимая команда с дефисом тоже есть).
- [x] Внешний HTTP 200 и новый SQL-ряд (задача 4), проект остановлен.
- [x] Dive и извлечение Terraform из слоя сохранённого образа (задача 6).
- [x] Подлинные текстовые журналы и отрисованные визуальные выдержки задач 1, 3, 4, 6. Они не выдаются за снимки экрана современной ОС.
- [ ] Отправка эксперту.
