# ansible_wiki

Набор Ansible-плейбуков и примеров для настройки серверов.

- [`freeipa/`](./freeipa/) — подготовка Rocky Linux, установка FreeIPA и Molecule-тесты.
- [`ansible/`](./ansible/) — роли Docker и Nginx для Debian/Ubuntu, локальное резервное копирование и общая настройка Debian/Ubuntu/Rocky Linux.
- [`vagrant/`](./vagrant/) — конфигурация Vagrant для тестовых виртуальных машин.

GitHub Actions запускает Ansible lint и syntax-check для плейбуков, интеграционные тесты Docker-, Nginx-, backup- и Linux baseline-ролей, а также отдельный Molecule-тест FreeIPA baseline.

Инструкции по развёртыванию FreeIPA — в [`freeipa/README.md`](./freeipa/README.md).
