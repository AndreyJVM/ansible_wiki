# Ansible Wiki

Набор Ansible-плейбуков и ролей для настройки Linux-серверов, тестовых VPS и
лабораторных стендов. Здесь есть общий baseline для небольших серверов,
установка Docker и Nginx, локальное резервное копирование и отдельный сценарий
развёртывания FreeIPA.

## Быстрый старт: базовая настройка тестового VPS

Плейбук `ansible/playbooks/test-vps-baseline.yml` настраивает серверы из группы
`test_vps` с помощью роли `linux_baseline`. По умолчанию он устанавливает
`ca-certificates`, `curl`, `chrony` и `tzdata`, задаёт часовой пояс UTC,
настраивает NTP-пулы и включает службу chrony. Поддерживаются Debian, Ubuntu и
Rocky Linux.

### 1. Установите Ansible на управляющий компьютер

Нужен Python 3.12 или новее. Команды ниже выполняются из каталога `ansible/`;
виртуальное окружение не устанавливает зависимости проекта глобально:

```shell
cd ansible
python3 -m venv .venv
source .venv/bin/activate
python -m pip install -r ../.github/requirements-ansible.txt
ansible-galaxy collection install community.general
```

Оставьте виртуальное окружение активным, пока выполняете команды Ansible.

Для подключения к VPS нужен SSH-доступ. Ansible использует текущего
пользователя и SSH-ключ по умолчанию; если нужен другой ключ или пароль,
укажите их при запуске.

### 2. Создайте свой inventory для тестовых машин

Скопируйте пример и замените адрес и пользователя на данные своего VPS:

```shell
cp inventory/test-vps.example.yml inventory/test-vps.yml
```

Файл `inventory/test-vps.yml` добавлен в `.gitignore`, поэтому локальные адреса
и настройки доступа случайно не попадут в коммит. Не храните в inventory
пароли или приватные SSH-ключи.

Пример:

```yaml
all:
  children:
    test_vps:
      hosts:
        test-vps-01:
          ansible_host: 203.0.113.10
          ansible_user: ubuntu
```

`203.0.113.10` — зарезервированный документационный адрес; замените его на IP
своего VPS. Пользователь (`ubuntu` в примере) зависит от образа VPS.

Проверьте SSH-соединение:

```shell
ansible -i inventory/test-vps.yml test_vps -m ansible.builtin.ping
```

Если SSH-ключ не используется по умолчанию, передайте его явно:

```shell
ansible -i inventory/test-vps.yml test_vps \
  -m ansible.builtin.ping --private-key ~/.ssh/id_ed25519
```

### 3. Проверьте и запустите настройку

Сначала проверьте синтаксис и посмотрите предполагаемые изменения:

```shell
ansible-playbook -i inventory/test-vps.yml \
  playbooks/test-vps-baseline.yml --syntax-check

ansible-playbook -i inventory/test-vps.yml \
  playbooks/test-vps-baseline.yml --check --diff
```

Затем примените настройки:

```shell
ansible-playbook -i inventory/test-vps.yml \
  playbooks/test-vps-baseline.yml
```

Если удалённый пользователь запрашивает пароль для `sudo`, добавьте
`--ask-become-pass` (`-K`). Для SSH-пароля используйте
`--ask-pass` (`-k`); не записывайте пароли в команду или репозиторий.

Режим `--check` — предварительная проверка, а не гарантия результата: некоторые
модули не могут полностью предсказать изменения без выполнения на целевой
машине. Для экспериментов используйте тестовый сервер и убедитесь, что у вас
есть доступ к консоли VPS.

## Структура проекта

| Путь | Назначение |
| --- | --- |
| `ansible/playbooks/test-vps-baseline.yml` | Базовая настройка группы `test_vps` |
| `ansible/playbooks/01-step-server.yml` | Установка дополнительного набора пакетов на Debian/Ubuntu |
| `ansible/roles/linux_baseline/` | Общие пакеты, часовой пояс и chrony для Debian, Ubuntu и Rocky Linux |
| `ansible/roles/docker/` | Docker Engine и Compose на Debian/Ubuntu |
| `ansible/roles/nginx/` | Nginx и простой управляемый виртуальный хост на Debian/Ubuntu |
| `ansible/roles/backup/` | Локальные архивные копии по расписанию systemd |
| `ansible/inventory/` | Примеры inventory; `production.yml` содержит настройки конкретного сервера |
| `freeipa/` | Подготовка Rocky Linux и развёртывание FreeIPA |
| `vagrant/` | Локальные виртуальные машины для лабораторных экспериментов |

`ansible/playbooks/01-step-server.yml` — отдельный старый сценарий для группы
`my_server`: он устанавливает `curl`, `wget`, `git`, `htop`, `tmux` и `ufw` на
Debian/Ubuntu. Он не включает `linux_baseline` и сам по себе не настраивает
правила firewall. Для общей начальной настройки новых тестовых VPS используйте
`test-vps-baseline.yml`.

## Другие сценарии и документация

- [Linux baseline](ansible/roles/linux_baseline/README.md) — переменные и
  подробности общей настройки.
- [Docker](ansible/roles/docker/README.md), [Nginx](ansible/roles/nginx/README.md)
  и [резервное копирование](ansible/roles/backup/README.md) — требования,
  параметры ролей и примеры запуска.
- [FreeIPA](freeipa/README.md) — отдельная пошаговая инструкция; команды в ней
  выполняются из каталога `freeipa/`.
- [Vagrant](vagrant/README.md) — запуск локальной лаборатории.

Роли Docker, Nginx и backup устанавливают и настраивают компоненты с повышенными
правами. Перед запуском их интеграционных тестов прочитайте README роли:
некоторые тесты устанавливают службы на текущую машину и предназначены для
одноразовых тестовых систем.

## Проверки проекта

CI выполняет syntax-check, ansible-lint и интеграционные тесты ролей на свежей
Ubuntu-машине. Для локальной проверки baseline-роли на текущей машине используйте
только временную тестовую систему:

```shell
cd ansible
ansible-playbook -i roles/linux_baseline/tests/inventory \
  roles/linux_baseline/tests/test.yml
```

Этот тест устанавливает пакеты и меняет часовой пояс и конфигурацию NTP на
машине, где он запущен. Для остальных интеграционных тестов и FreeIPA смотрите
инструкции в README соответствующих ролей и каталога.
