# Docker Compose — практическая работа

Леонид Кокорев · SHVIRTD-38 · 20 декабря 2026 г. · [Условие задания](https://github.com/netology-code/virtd-homeworks/blob/shvirtd-1/05-virt-03-docker-intro/README.md)

Прогон выполнен на локальной рабочей станции в Ubuntu 24.04 под WSL 2. Docker Desktop предоставил Linux Engine 28.5.2 для `linux/amd64`, версия Compose — `v2.40.3-desktop.1`. Все опубликованные порты привязаны к `127.0.0.1`.

## 1. Собственный образ nginx

[Dockerfile](Dockerfile) наследует `nginx:1.29.0` и копирует [index.html](index.html) в `/usr/share/nginx/html/index.html`. Локальная сборка с тегом `custom-nginx:1.0.0` получила ID `51111ed8b304`. В этом прогоне образ опубликован только в локальном registry из задачи 5. Публичной ссылки Docker Hub нет.

![Локальная сборка custom-nginx:1.0.0 и версия Linux Engine](screenshots/01b-image-built.png)

<details>
<summary>Исходные файлы и контрольная сумма страницы</summary>

![Исходный Dockerfile, HTML и SHA-256 файла](screenshots/01a-build-sources.png)

</details>

## 2. Запуск и проверка страницы

Контейнер запущен в фоне как `Leonid-Kokorev-custom-nginx-t2` с публикацией `127.0.0.1:8080:80`. После `docker rename` имя стало `custom-nginx-t2`. До и после переименования `docker ps` показал один и тот же ID `9f0c16a48f02`, поэтому пересоздания не было.

Команды запуска и проверки из Bash

```bash
docker run -d --name Leonid-Kokorev-custom-nginx-t2 -p 127.0.0.1:8080:80 custom-nginx:1.0.0
docker rename Leonid-Kokorev-custom-nginx-t2 custom-nginx-t2
curl -fsS http://127.0.0.1:8080/
date +"%d-%m-%Y %T.%N %Z" ; sleep 0.150 ; docker ps ; ss -tlpn | grep 127.0.0.1:8080 ; docker logs custom-nginx-t2 -n1 ; docker exec -it custom-nginx-t2 base64 /usr/share/nginx/html/index.html
```

Запрос к `http://127.0.0.1:8080/` вернул HTTP 200 и 95 байт. SHA-256 тела ответа совпал с SHA-256 исходного HTML. Совпало и содержимое файлов в Base64.

![Запуск с ФИО, переименование без изменения ID, HTTP и контрольные суммы](screenshots/02a-run-rename-http.png)

![Дата, пауза, docker ps, ss, последняя запись журнала и Base64](screenshots/02b-checks.png)

## 3. Сигнал основному процессу и смена порта

### Почему контейнер остановился

Команда `docker attach custom-nginx-t2` подключила терминал к потокам основного процесса. Через этот терминал виден запрос с меткой `Netology-attach-check`. После одного нажатия Ctrl+C Docker передал nginx сигнал SIGINT. В журнале PID 1 записал `signal 2 (SIGINT) received, exiting`. Главный процесс завершился штатно, поэтому контейнер перешёл в состояние **Exited (0)**.

![Команда docker attach и запрос, полученный nginx](screenshots/03a-attach.png)

![Сигнал SIGINT, статус Exited (0) и перезапуск](screenshots/03b-sigint-exit-restart.png)

### Что изменилось после reload

После `docker start` через `docker exec -it custom-nginx-t2 bash` открыта отдельная оболочка. В контейнере установлены nano и curl. В файле `/etc/nginx/conf.d/default.conf` обе директивы `listen` изменены с 80 на 81. Конфигурация прошла `nginx -t`, затем выполнен `nginx -s reload`.

<details>
<summary>Установка редактора и сохранённый файл в nano</summary>

![Интерактивная оболочка Bash, установка nano и curl внутри контейнера](screenshots/03c-exec-nano-curl.png)

![Директивы listen IPv4 и IPv6 в nano после изменения](screenshots/03d-nano-listen81.png)

</details>

| Точка проверки | Фактический результат |
| --- | --- |
| Внутри контейнера, порт 80 | curl завершился с кодом 7, соединение установить не удалось |
| Внутри контейнера, порт 81 | nginx вернул страницу «I will be DevOps Engineer!» |
| С хоста WSL, порт 8080 | `ss` показал LISTEN, `docker port` показал `80/tcp -> 127.0.0.1:8080`, curl завершился с кодом 56 |

Выход из Bash завершил только процесс, запущенный через `exec`. Nginx продолжал работать на 81. Правило публикации порта осталось прежним, поэтому Docker по-прежнему направлял запросы с хостового 8080 на внутренний 80, где nginx больше не слушал. Работающий контейнер удалён через `docker rm -f custom-nginx-t2`. Необязательный пункт со сменой публикации без пересоздания не выполнялся.

![Сохранённые изменения, проверка, reload, curl на 80 и 81, выход из Bash](screenshots/03e-reload-80-81.png)

![Старая публикация 8080, ошибка curl и удаление работающего контейнера](screenshots/03f-host-port-and-remove.png)

## 4. Общий каталог CentOS и Debian

Оба контейнера получили один и тот же пустой рабочий каталог хоста через `-v "$PWD:/data"`. В CentOS 7 создан файл `centos.txt` со строкой «Из CentOS», на хосте — `host.txt` со строкой «С хоста». В Debian Bookworm видны оба файла, их содержимое и контрольные суммы совпадают с хостом.

Оба bind mount указывают на один каталог. Файлы остались на хосте и после удаления контейнеров.

![Оба запуска с bind mount, запись двух файлов и проверка из Debian](screenshots/04a-shared-bind.png)

![Общий путь монтирования, удаление контейнеров и оставшиеся на хосте файлы](screenshots/04b-mounts-and-remove.png)

## 5. Docker Compose, локальный registry и Portainer

### Выбор манифеста

Проект во всех командах один и тот же — `netology-t5-lk201226`. Сначала в `compose.yaml` скопирован [исходный вариант с Portainer](task5/compose.baseline.yaml). В каталоге также был [docker-compose.yaml](task5/docker-compose.yaml) с registry. При автоматическом поиске Compose отдаёт приоритет имени `compose.yaml`. Команда `config --services` вывела только `portainer`, и первый `up -d` запустил один контейнер.

![Два конкурирующих имени и выбор compose.yaml](screenshots/05d-baseline-manifests.png)

![Первый запуск с единственным сервисом Portainer](screenshots/05e-portainer-up.png)

### Подключение второго файла

В итоговом [compose.yaml](task5/compose.yaml) использован `include`.

```yaml
include:
  - ./compose.baseline.yaml
  - ./docker-compose.yaml
```

Повторный `up -d` сохранил работающий Portainer и запустил registry. Публикации — `127.0.0.1:9443` для HTTPS-интерфейса Portainer CE 2.45.6 и `127.0.0.1:5000` для registry. Для начальной настройки использован штатный API с одноразовым setup token. Администратор создан через 1,85 с после старта. В интерфейсе выбрано локальное окружение `local`. В учебном манифесте у Portainer есть доступ к `/var/run/docker.sock`. Для доступа с этого компьютера достаточно опубликовать штатный HTTPS-порт 9443 на loopback. Режим `network_mode: host` не потребовался.

![Повторный запуск в том же проекте после добавления include](screenshots/05f-include-up.png)

<details>
<summary>Локальное окружение Portainer и дополнительная проверка трёх вариантов манифеста в PowerShell</summary>

![Portainer CE и локальное окружение Docker](screenshots/05e2-portainer-local.png)

![Дополнительная проверка в PowerShell до подключения include](screenshots/05a-compose-priority.png)

![Дополнительная проверка в PowerShell с include](screenshots/05b-compose-include.png)

![Дополнительная проверка в PowerShell без compose.yaml](screenshots/05c-compose-registry-only.png)

</details>

### Публикация образа в registry

Для `custom-nginx:1.0.0` создан тег `127.0.0.1:5000/custom-nginx:latest`. После `docker push` запрос к `/v2/custom-nginx/tags/list` вернул `latest`. Заголовок `Docker-Content-Digest` манифеста в registry совпал с полным идентификатором собранного образа.

![Публикация в registry, список тегов и совпадение digest](screenshots/05g-registry-push.png)

### Развёрнутый Stack

В **local → Stacks → Add stack → Web editor** вставлено содержимое [stack.yaml](task5/stack.yaml). Стек `netology-nginx` запустил контейнер `netology-nginx-nginx-1` из локального registry. Docker перенаправляет запросы с порта 9090 хоста на порт 80 контейнера. На `http://127.0.0.1:9090/` получен HTTP 200. Тело ответа побайтно совпало с исходным `index.html`.

![Portainer Stack с работающим nginx и портом 9090](screenshots/05i-stack-deployed.png)

![Проверка 9090, HTTP 200 и совпадение SHA-256](screenshots/05j-stack-http.png)

<details>
<summary>Web editor, сохранённый манифест, контейнеры и список стеков</summary>

![Параметры стека netology-nginx в Web editor](screenshots/05h-web-editor.png)

![Манифест сохранённого стека и работающий контейнер](screenshots/05k-stack-editor.png)

![Три запущенных контейнера в локальном окружении](screenshots/05l-containers.png)

![Стек netology-nginx в списке Stacks](screenshots/05n-stacks-list.png)

</details>

### Inspect → Tree

В **Containers → netology-nginx-nginx-1 → Inspect → Tree** раскрыт объект `Config`. На одном снимке виден весь участок от `AppArmorProfile` до `Driver`, включая `Image`, `ExposedPorts` и метки стека.

![Portainer Inspect → Tree, раскрытый Config от AppArmorProfile до Driver](screenshots/05m-inspect-config.png)

### Предупреждение об orphan-контейнере и остановка

После проверки страницы на порту 9090 учебный стек удалён через Portainer. В рабочей папке `compose.yaml` переименован в `compose.with-include.saved`. При следующем `up -d` Compose прочитал оставшийся `docker-compose.yaml`. В нём описан только registry. По метке проекта Compose нашёл ещё работающий Portainer, для которого в текущей конфигурации больше не было сервиса. Поэтому появилось предупреждение `Found orphan containers`.

<details>
<summary>Список стеков после удаления учебного nginx</summary>

![Список Stacks после удаления netology-nginx](screenshots/05o-stack-removed.png)

</details>

![Предупреждение о контейнере Portainer после переименования compose.yaml](screenshots/05p-orphan-warning.png)

Команда `docker compose -p netology-t5-lk201226 up -d --remove-orphans` убрала Portainer. Проверка тегов подтвердила, что registry продолжил отвечать. Весь оставшийся проект остановлен одной командой.

```bash
docker compose -p netology-t5-lk201226 down --remove-orphans
```

Она удалила контейнер registry и сеть проекта. Последующие проверки по метке проекта вернули пустые списки контейнеров и сетей.

![Удаление orphan-контейнера, работающий registry и завершение проекта одной командой](screenshots/05q-orphan-and-down.png)

### Документация

- [Docker Compose и выбор имени файла](https://docs.docker.com/compose/intro/compose-application-model/#the-compose-file)
- [Подключение файлов через include](https://docs.docker.com/compose/how-tos/multiple-compose-files/include/)
- [Установка и HTTPS-интерфейс Portainer CE](https://docs.portainer.io/start/install-ce/server/docker/linux)
- [Первоначальная настройка Portainer](https://docs.portainer.io/start/install-ce/server/setup)

