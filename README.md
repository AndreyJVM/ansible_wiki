# ansible_wiki

Набор Ansible-плейбуков и примеров для настройки серверов.

- [`freeipa/`](./freeipa/) — подготовка Rocky Linux, установка FreeIPA и Molecule-тесты.
- [`ansible/`](./ansible/) — примеры плейбуков и роль для Docker.
- [`vagrant/`](./vagrant/) — конфигурация Vagrant для тестовых виртуальных машин.

GitHub Actions запускает Ansible lint и syntax-check для всех плейбуков; Molecule отдельно проверяет FreeIPA baseline.

Инструкции по развёртыванию FreeIPA — в [`freeipa/README.md`](./freeipa/README.md).
