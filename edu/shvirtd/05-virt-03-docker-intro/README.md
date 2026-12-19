# Docker Compose — практическое задание

SHVIRTD-38 · [Условие Нетологии](https://github.com/netology-code/virtd-homeworks/blob/shvirtd-1/05-virt-03-docker-intro/README.md)

Ниже приведено воспроизводимое решение. Контейнеры и Portainer в этой среде не запускались: фактические скриншоты для сдачи нужно приложить после прогона. Выполнять на отдельной учебной Linux-ВМ с Docker Engine, Compose ≥2.20 и обычным локальным Docker-контекстом. Порты 8080, 5000, 9090 и 9443 должны быть свободны, ничего постороннего не останавливаем. Команды задач 1–3 выполняются из папки с этим README.

## 1. Собственный образ nginx

[Dockerfile](Dockerfile) наследует `nginx:1.29.0` и заменяет его страницу на [index.html](index.html).

```bash
docker version
docker compose version
docker build --pull -t custom-nginx:1.0.0 .
docker image ls custom-nginx
```

Если есть доступ к Docker Hub, создай свой публичный репозиторий `custom-nginx`, задай имя и опубликуй образ:

```bash
read -r -p 'Docker Hub username: ' HUB_USER
test -n "$HUB_USER" && docker login &&
  docker tag custom-nginx:1.0.0 "$HUB_USER/custom-nginx:1.0.0" &&
  docker push "$HUB_USER/custom-nginx:1.0.0"
```

В отчёт добавь **свою** ссылку на репозиторий Docker Hub и тег `1.0.0`. Публикация по условию нужна только при наличии доступа. Без него укажи это и приложи фактическую локальную сборку; задачи 2–5 работают и без публикации.

## 2. Запуск и проверка страницы

```bash
docker run -d --name Leonid-Kokorev-custom-nginx-t2 \
  -p 127.0.0.1:8080:80 custom-nginx:1.0.0
docker rename Leonid-Kokorev-custom-nginx-t2 custom-nginx-t2
curl -fsS http://127.0.0.1:8080/
date +"%d-%m-%Y %T.%N %Z"; sleep 0.150; docker ps
ss -tlpn | grep -F '127.0.0.1:8080'
docker logs custom-nginx-t2 -n1
docker exec -it custom-nginx-t2 base64 /usr/share/nginx/html/index.html
```

При отключённом Docker userland-proxy публикация может работать через NAT без отдельного слушающего сокета в `ss`. В этом случае добавь реальный вывод `docker port custom-nginx-t2` и успешный `curl`, а не придумывай строку `ss`. Для скриншота нужны команда и её вывод.

## 3. Attach, сигнал и изменение порта

```bash
docker attach custom-nginx-t2
# В прикреплённом терминале нажать Ctrl+C один раз.
docker ps -a --filter name=custom-nginx-t2
docker start custom-nginx-t2
docker exec -it custom-nginx-t2 bash
```

`attach` подключается к потокам основного процесса. При штатном проксировании сигналов Ctrl+C передаёт SIGINT этому процессу; когда PID 1 nginx завершится, контейнер остановится. Отрази фактический статус из `docker ps -a`. `exec` ниже запускает отдельную оболочку: выход из неё не завершает nginx.

Внутри контейнера:

```bash
apt-get update && apt-get install -y --no-install-recommends nano curl
nano /etc/nginx/conf.d/default.conf
# В обеих строках listen заменить 80 на 81, включая [::]:80, если она есть.
nginx -t && nginx -s reload
curl --max-time 3 http://127.0.0.1:80
curl --max-time 3 http://127.0.0.1:81
exit
```

На хосте:

```bash
ss -tlpn | grep -F '127.0.0.1:8080'
docker port custom-nginx-t2
curl --max-time 3 http://127.0.0.1:8080/
docker rm -f custom-nginx-t2
```

После перезагрузки конфигурации nginx принимает соединения на 81, а Docker всё ещё направляет хостовый 8080 на **80 внутри контейнера**. `docker port` показывает это старое соответствие независимо от того, слушает ли nginx. Дополнительное задание со сменой публикации без пересоздания не включено. В отчёт нужны скриншоты attach/остановки, 80/81 и проверки с хоста.

## 4. Общий каталог CentOS и Debian

Запускай этот блок в Bash: временная пустая папка нужна, чтобы не монтировать в контейнер весь репозиторий.

```bash
(
  set -e
  cd "$(mktemp -d)"
  docker run -d --name netology-t4-centos -v "$PWD:/data" centos:7 sleep infinity
  docker run -d --name netology-t4-debian -v "$PWD:/data" debian:bookworm-slim sleep infinity
  docker exec netology-t4-centos sh -c 'printf "%s\n" "Из CentOS" > /data/centos.txt'
  printf '%s\n' 'С хоста' > host.txt
  docker exec netology-t4-debian sh -c 'ls -l /data; cat /data/centos.txt /data/host.txt'
)
docker rm -f netology-t4-centos netology-t4-debian
```

Debian видит оба файла: два bind mount указывают на один каталог хоста. CentOS 7 здесь только как требуемый учебный образ; не используй его для рабочих сервисов. Добавь скрин вывода `ls` и `cat`.

## 5. Приоритет Compose, registry и Portainer

Эта работа даёт Portainer доступ к Docker через сокет, поэтому выполняй её только на учебной ВМ. Registry и оба веб-интерфейса привязаны к localhost, а не к публичному адресу ВМ. Используется актуальный HTTPS-порт Portainer 9443 вместо указанного в задании старого HTTP-порта 9000 ([документация Portainer](https://docs.portainer.io/start/install-ce/server/docker/linux)).

Сначала положи оба конкурирующих имени в отдельный каталог. Потом в той же папке замени основной манифест на версию с `include`:

```bash
src="$PWD/task5"
work="$(mktemp -d)"
cp "$src/"*.yaml "$work/"
cd "$work"
unset COMPOSE_FILE
cp compose.baseline.yaml compose.yaml
docker compose -p netology-t5 config --services
docker compose -p netology-t5 up -d
docker compose -p netology-t5 ps
cp "$src/compose.yaml" ./compose.yaml
docker compose -p netology-t5 config --services
docker compose -p netology-t5 up -d
docker compose -p netology-t5 ps
curl -fsS http://127.0.0.1:5000/v2/
docker tag custom-nginx:1.0.0 127.0.0.1:5000/custom-nginx:latest
docker push 127.0.0.1:5000/custom-nginx:latest
curl -fsS http://127.0.0.1:5000/v2/custom-nginx/tags/list
cat stack.yaml
```

Сначала выбирается только `compose.yaml`: это имя приоритетнее совместимого `docker-compose.yaml`. После замены [compose.yaml](task5/compose.yaml) подключает и базовый манифест Portainer, и [манифест registry](task5/docker-compose.yaml). См. [порядок выбора файла](https://docs.docker.com/compose/intro/compose-application-model/#the-compose-file) и [include](https://docs.docker.com/compose/how-tos/multiple-compose-files/include/).

1. Открой `https://127.0.0.1:9443`; для удалённой ВМ используй SSH-проброс на localhost. Заверши штатную первоначальную настройку Portainer; не публикуй пароль или setup token. Если установка ожидает token, следуй подсказке в интерфейсе/документации и не включай токен в скриншоты.
2. **Local → Stacks → Add stack → Web editor**: разверни [stack.yaml](task5/stack.yaml) под именем `netology-nginx`. Прямо на ВМ вызови `curl -fsS http://127.0.0.1:9090/`.
3. **Containers → nginx → Inspect → Tree**: раскрой `Config` и сделай скрин раздела от `AppArmorProfile` до `Driver`. Сделай отдельный скрин страницы развёрнутого Stack. После съёмки удали **только** учебный stack `netology-nginx` через Portainer.
4. Теперь убери основной манифест только из временной папки и оставь тот же project name:

```bash
mv compose.yaml compose.with-include.saved
docker compose -p netology-t5 up -d
docker compose -p netology-t5 up -d --remove-orphans
docker compose -p netology-t5 down --remove-orphans
```

После удаления `compose.yaml` Compose берёт оставшийся `docker-compose.yaml`. Запущенный ранее `portainer` относится к тому же проекту, но больше не описан, поэтому появляется предупреждение об orphan. `up --remove-orphans` убирает его; последняя команда гасит проект одним вызовом без удаления томов. Это проект только для этой работы.

## Что проверено

На Docker Compose v2.40.3 команда `config --services` вернула `portainer` для исходного варианта, `portainer` и `registry` с `include`, `registry` после удаления основного файла и `nginx` для Portainer Stack. Все Bash-блоки прошли `bash -n`. Docker Engine не был доступен, поэтому сборка образа, запуск контейнеров, остановка по сигналу, push и интерфейс Portainer здесь не проверялись.

## Перед отправкой

- Добавить фактическую ссылку Docker Hub, если был доступ.
- Вставить реальные скриншоты задач 2–5, включая Portainer Stack и Inspect; не показывать токены и пароли.
- Отправить ссылку **на этот README.md** через карточку задания. Исходники и объяснения готовы; отсутствие скриншотов не означает, что практическая проверка пройдена.
