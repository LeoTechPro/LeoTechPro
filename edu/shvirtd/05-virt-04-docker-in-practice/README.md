# SHVIRTD-38 · Практическое применение Docker

**Черновик решения, без нового выполнения.** Подготовлены конфигурации и команды по [текущему ДЗ](https://github.com/netology-code/virtd-homeworks/tree/shvirtd-1/05-virt-04-docker-in-practice). Фактический результат этого задания (HTTP 8090, SQL, Yandex Cloud и Terraform) пока не найден; скриншоты предыдущих работ не выдаются за новый результат.

Нетология: [практическое задание](https://netology.ru/profile/program/shvirtd-38/lessons/699244/lesson_items/3737132). Таймер здесь не запускался. 

## Задача 0 · Docker Compose V2

Доказательство нового выполнения: нужно подтвердить на выбранной учебной машине.
```bash
docker-compose --version    # ожидается command not found на Linux без legacy V1
docker compose version      # требуется v2.24.x или выше
```
[Реальная предыдущая работа с Docker Compose](../05-virt-03-docker-intro/README.md) и [августовская ВМ](../05-virt-01-basics/README.md) подтверждают знакомство с Docker/Compose. Они не подтверждают запуск именно данного стенда.

## Задача 1 · Сборка Python

Создать собственный fork [учебного проекта](https://github.com/netology-code/shvirtd-example-python). Добавить пять файлов из этого каталога в корень **своего fork**, не менять исходные файлы:
- [Dockerfile.python](Dockerfile.python) — multi-stage, Python 3.12-slim, COPY . ., CMD uvicorn;
- [compose.yaml](compose.yaml);
- [.dockerignore](.dockerignore);
- [.gitignore](.gitignore);
- [deploy.sh](deploy.sh).

Оригинальные файлы, включая LICENSE (MIT), main.py, proxy.yaml, каталоги nginx/haproxy и requirements.txt, остаются в fork. В upstream .env — учебные значения. Файл уже отслеживается Git, поэтому .gitignore сам по себе не предотвращает публикацию изменённого .env. Настраивать уникальные временные пароли только в локальной копии, до открытия порта наружу, не коммитить их и не использовать рабочие секреты.

```bash
docker build -f Dockerfile.python -t shvirtd-python:local .
```

Результат сборки: **не проверен в этом проходе**.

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

Нужны подлинные результаты HTTP и SQL, скриншот SQL; ранее не найдены.

## Задача 4 · Yandex Cloud

Использовать отдельную учебную ВМ 2 ГБ, в той же учебной среде, не рабочий VDS. Установить Docker Engine и Compose plugin официальным способом для выбранного Linux-дистрибутива. Перенести все пять файлов в свой fork. В каталоге с deploy.sh выполнить на ВМ с правами записи в /opt:

```bash
export FORK_URL='https://github.com/<свой-профиль>/shvirtd-example-python.git'
bash deploy.sh
```
Перед подтверждением запуска изменить учебные пароли в .env в свежем clone; не раскрывать их в репозитории. Скрипт не перезаписывает существующий каталог. Разрешить 8090 только на время внешнего теста. Проверить внешний HTTP (например, [check-host](https://check-host.net/check-http)), повторить SQL из задачи 3, сохранить реальные скриншоты и ссылку на собственный fork. После проверки закрыть доступ и удалить ненужные облачные ресурсы. Не создавать облачные ресурсы без проверки учебного гранта/стоимости.

Ранее выполненная учебная ВМ (задание 1) не является доказательством выполнения этого этапа. Fork, внешний HTTP и SQL пока не подтверждены.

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
tar -tf terraform-extract/<layer.tar> | grep -E '^([.]/)?bin/terraform$'
tar -xOf terraform-extract/<layer.tar> bin/terraform > terraform
chmod +x terraform
./terraform version
```
Скриншоты dive, docker save, извлечения и версии нужно подтвердить реальным запуском. Ничего заново не скачивалось и не выполнялось.

Задачи 2 и 5 — необязательные, не заявляю их выполненными. 

## Готовность к отправке
- [x] Конфигурации и воспроизводимый план подготовлены по исходникам учебного проекта.
- [ ] Собственный fork и его пять добавленных файлов подтверждены.
- [ ] Реальные скриншоты задач 0, 1, 3, 4, 6 восстановлены либо получены.
- [ ] Проверка внешнего HTTP и SQL подтверждена.
- [ ] Отправка эксперту (таймер задания не включать до готовности).
