# ansible_wiki

Набор Ansible-плейбуков и примеров для настройки серверов.

- [`freeipa/`](./freeipa/) — подготовка Rocky Linux, установка FreeIPA и Molecule-тесты.
- [`ansible/`](./ansible/) — примеры плейбуков и роль для установки Docker на Debian/Ubuntu.
- [`vagrant/`](./vagrant/) — конфигурация Vagrant для тестовых виртуальных машин.

GitHub Actions запускает Ansible lint и syntax-check для плейбуков, интеграционный тест Docker-роли и отдельный Molecule-тест FreeIPA baseline.

Инструкции по развёртыванию FreeIPA — в [`freeipa/README.md`](./freeipa/README.md).
