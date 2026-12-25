# SHVIRTD-38 · Docker Swarm

[Задание Нетологии, 3737139](https://netology.ru/profile/program/shvirtd-38/lessons/699245/lesson_items/3737139) · [Условия](https://github.com/netology-code/virtd-homeworks/tree/shvirtd-1/05-virt-05-docker-swarm).

Это добровольная самопроверка. **25.12.2026 выполнена локальная практическая альтернатива**: настоящий кластер Docker Swarm из трёх независимых Docker Engine (одна manager и две worker) в изолированных сетевых пространствах WSL2. Три отдельные ВМ в Yandex Cloud не создавались; это отличается от исходного требования задания 1.

## Задача 1 · Локальный кластер из трёх узлов

### Среда и изоляция

- Windows, Ubuntu 24.04.4 LTS в WSL2, Linux amd64.
- Docker Engine 29.1.3 из официального пакета Ubuntu `docker.io_29.1.3-0ubuntu3~24.04.2_amd64.deb` (SHA-256 `bd5c22d42d4ce3021958b7a8d627701597f61a1a9867ba83fe3c841f04991e3a`).
- Пакеты Docker, containerd, runc, iptables и библиотеки скачаны через apt и распакованы в отдельный временный каталог. Системная установка, глобальный Docker Desktop и системная служба Docker не использовались.
- В отдельном пространстве сети создан приватный bridge, затем три независимых сетевых пространства и UTS (имена узлов) с адресами `10.77.0.1`, `10.77.0.2`, `10.77.0.3`. У каждого экземпляра dockerd свой Unix socket, data-root, exec-root и pidfile. Хостовая сеть и внешние порты не использовались.

### Команды Swarm

На manager через его выделенный Unix socket выполнен `docker swarm init` с адресом `10.77.0.1`:

```bash
docker swarm init --advertise-addr 10.77.0.1 \
  --listen-addr 10.77.0.1:2377 --data-path-addr 10.77.0.1
docker swarm join-token -q worker
```

Команда присоединения выполнена по одному разу на выделенных worker с их адресами `10.77.0.2` и `10.77.0.3`; токен передавался только в приватной сети и не записан в отчёт. Все команды использовали Unix socket соответствующего dockerd.

На manager:

```bash
docker node ls
```

Фактический результат (25.12.2026, время испытания около 11:29 UTC):

```text
ID                            HOSTNAME   STATUS    AVAILABILITY   MANAGER STATUS   ENGINE VERSION
9vh9xonnwd5p60dblxztl0oj3 *   manager    Ready     Active         Leader           29.1.3
lmysjv0qqwbs2mcrw4y5phh7x     worker1    Ready     Active                          29.1.3
jdn7x2vye7chdmwdcqor4h9f9     worker2    Ready     Active                          29.1.3
node count=3
roles: manager: swarm=active manager=true
worker1: swarm=active manager=false
worker2: swarm=active manager=false
PASS: 1 manager/2 workers Ready Active in independent local network namespaces.
```

Проверка подтверждает три настоящих узла Swarm в состоянии Ready/Active, ровно один Leader и два worker. Это не три облачные виртуальные машины.

После проверки выполнен `docker swarm leave --force` только через Unix sockets собственных узлов. Три выделенных dockerd остановлены; собственные runtime-каталоги, скачанные пакеты и распакованные бинарники удалены. Повторная проверка: процессов dockerd и containerd нет, глобального сокета Docker и приватного временного bridge в основной сети нет; Docker Desktop не запускался. Журнал и сценарий воспроизведения сохранены локально.

[Фактический вывод (текст)](evidence/swarm-local.txt) · [Визуальная выдержка терминального вывода](evidence/swarm-local.png). Изображение является отрисованной выдержкой подлинного терминального вывода, не снимком экрана ОС.

## Задачи 2 и 3 — необязательные

Деплой Python-проекта, Terraform/Ansible и Grafana не выполнялись. [Фактически выполненная предыдущая практика Docker](../05-virt-04-docker-in-practice/README.md) и [собственный fork](https://github.com/LeoTechPro/shvirtd-example-python) доступны отдельно.
