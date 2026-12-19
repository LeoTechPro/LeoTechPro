# Практика 2. Применение принципов IaaC в работе с виртуальными машинами

Курс SHVIRTD-38, [условие Нетологии](https://github.com/netology-code/virtd-homeworks/tree/shvirtd-1/05-virt-02-iaac). Это оформленное решение с исходниками. Локальная VirtualBox-ВМ и облачный образ по этим исходникам ещё не запускались: ниже приведён порядок проверки, а не отчёт о выполненном запуске.

## 1. Инструменты

На личном Linux-компьютере или локальной Linux-ВМ с доступной вложенной виртуализацией нужны VirtualBox, Vagrant, Packer, `yc` и SSH-клиент. Версии установленных программ проверяются командами:

```bash
VBoxManage --version
vagrant --version
packer version
yc version
```

[Рекомендации Нетологии по облачным расходам](https://github.com/netology-code/devops-materials/blob/master/cloudwork.MD).

## 2. Локальная ВМ (Vagrant / VirtualBox)

[Vagrantfile](src/Vagrantfile) адаптирован из задания: Ubuntu 24.04, одна ВМ, 1 vCPU и 1 ГиБ памяти. Docker Engine и плагин Compose устанавливаются общим [скриптом провижининга](src/install-docker.sh). SSH используется через штатный механизм Vagrant; сохранять закрытый ключ в проект не нужно.

```bash
cd edu/shvirtd/05-virt-02-iaac/src
vagrant validate
vagrant up --provider=virtualbox
vagrant ssh -c 'sudo docker version && docker compose version'
```

Ожидаемый результат: `docker version` показывает клиент и сервер, а `docker compose version` — версию плагина. Если VirtualBox не видит аппаратную виртуализацию, условие допускает остановиться на ошибке запуска ВМ и приложить её фактический вывод. Отключать Hyper-V ради этой практики не требуется.

## 3. Образ Debian (Packer / Yandex Cloud)

**Файл для загрузки:** [mydebian.pkr.hcl](src/mydebian.pkr.hcl). Для воспроизведения положите рядом [install-docker.sh](src/install-docker.sh). Packer берёт Debian 12 из семейства `debian-12`; скрипт устанавливает Docker Engine из [официального APT-репозитория Docker](https://docs.docker.com/engine/install/debian/), а также `htop` и `tmux`.

Подготовьте профиль YC, каталог и подсеть учебного проекта. Подставьте **свои** параметры из консоли. Токен берётся из профиля на время запуска и не сохраняется в исходниках:

```bash
cd edu/shvirtd/05-virt-02-iaac/src
yc init
export PKR_VAR_folder_id='<ID учебного каталога>'
export PKR_VAR_subnet_id='<ID подсети в ru-central1-a>'
export PKR_VAR_yc_token="$(yc iam create-token)"
packer init .
packer validate .
```

`packer build .` **создаёт платные ресурсы**. Запускайте только в учебном проекте после проверки бюджета. По окончании сбросьте переменную `unset PKR_VAR_yc_token`.

1. После успешной сборки найдите образ в консоли Yandex Cloud: **Compute Cloud → Образы**.
2. Создайте из него маленькую временную ВМ с собственным публичным SSH-ключом. В проверочной ВМ выполните:

   ```bash
   sudo docker version
   docker compose version
   htop --version
   tmux -V
   ```

3. После проверки удалите только созданные для практики ВМ и образ. Убедитесь, что не остались их диски и резервные публичные IP.
4. Для отчёта сохраните собственный вывод команд и подтверждение удаления. Не публикуйте токены, ключи или скриншоты с ними.

Документация: [сборка образа с Packer в Yandex Cloud](https://yandex.cloud/en/docs/tutorials/infrastructure-management/packer-quickstart), [Debian 12 в Marketplace](https://yandex.cloud/en/marketplace/products/yc/debian-12).

## Статус проверок

| Проверка | Статус |
| --- | --- |
| Синтаксис Bash и наличие обязательных пакетов в исходниках | Проверено статически |
| `vagrant validate`, `vagrant up`, проверка Docker в гостевой Ubuntu | Не запускались |
| `packer validate`, сборка образа, проверка Debian-ВМ по SSH и удаление ресурсов | Не запускались |
