# SHVIRTD-38 · Docker Swarm

**Черновик для самопроверки, а не отчёт о развёрнутом кластере.** Задание: [Нетология, 3737139](https://netology.ru/profile/program/shvirtd-38/lessons/699245/lesson_items/3737139), [условия](https://github.com/netology-code/virtd-homeworks/tree/shvirtd-1/05-virt-05-docker-swarm).

## Задача 1 · Кластер из 3 ВМ

План: три отдельные облачные ВМ в одной учебной сети, Docker Engine на каждой. Одна manager, две worker. Для обмена между узлами нужны TCP 2377, TCP/UDP 7946 и UDP 4789; правила сети ограничить внутренней сетью кластера. Не открывать Swarm и токены в интернет. Проверить учебный грант и стоимость, не использовать production.

На manager (подставить его частный IP):
```bash
docker swarm init --advertise-addr <MANAGER_PRIVATE_IP>
docker swarm join-token worker
```
На каждом из worker выполнить команду, выведенную manager (не публиковать join token):
```bash
docker swarm join --token <WORKER_TOKEN> <MANAGER_PRIVATE_IP>:2377
```
На manager:
```bash
docker node ls
```
Ожидаемый результат: три Ready узла, 1 Leader и 2 worker. Фактический вывод **не подтверждён**; вывод не выдумывается.

## Задачи 2 и 3 — необязательные

Деплой Python-проекта из предыдущего ДЗ и Terraform/Ansible/Grafana не заявляются выполненными. Удалить ненужные ресурсы после реальной практики; проект не разворачивался в ходе подготовки этой записи.

[Предыдущая подтверждённая практика Docker Compose](../05-virt-03-docker-intro/README.md) отдельно, не доказательство кластерной работы. Сохранить фактический вывод docker node ls и при наличии подлинные скриншоты перед отправкой самопроверки.
