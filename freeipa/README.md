# Развёртывание FreeIPA-сервера на Rocky Linux с помощью Ansible

Инструкция по подготовке хоста на базе Rocky Linux и установке сервера FreeIPA (включая встроенный DNS и NTP) с использованием коллекции `freeipa.ansible_freeipa`.

## Структура каталога

- `ansible.cfg` — локальная конфигурация Ansible (использует `inventory/hosts.ini` по умолчанию).
- `inventory/hosts.ini` — список целевых серверов в группе `[ipaserver]`.
- `group_vars/all.yml` — общие переменные развёртывания (домен, realm, DNS-форвардеры и т. д.).
- `group_vars/vault.yml` — зашифрованные пароли администратора FreeIPA и Directory Manager.
- `playbooks/system-baseline.yml` — подготовка Rocky Linux: firewall, `python3-pip` и `vm.swappiness`; общая настройка пакетов, часового пояса и chrony выполняется ролью `ansible/roles/linux_baseline`.
- `playbooks/install-server.yml` — установка и настройка FreeIPA-сервера ролью `freeipa.ansible_freeipa.ipaserver`.

## Предварительные требования

1. На управляющем узле установлен Ansible и доступны необходимые коллекции.
2. Целевой хост работает под управлением Rocky Linux и удовлетворяет требованиям FreeIPA:
   - настроен корректный FQDN (например, `hw-ad-01.lab.local`);
   - назначен статический IP-адрес и настроено разрешение собственного FQDN (через `/etc/hosts` или DNS);
   - настроен SSH-доступ для пользователя с правами `sudo` (в `group_vars/all.yml` включён `ansible_become: true`).

> Все команды ниже предполагают запуск из директории `freeipa/`, чтобы Ansible использовал локальный `ansible.cfg`.

## Пошаговая инструкция

### 1. Установите необходимые коллекции Ansible

```shell
ansible-galaxy collection install freeipa.ansible_freeipa ansible.posix community.general
```

### 2. Настройте инвентарь

Откройте `inventory/hosts.ini` и укажите FQDN целевого сервера, его IP-адрес (`ansible_host`) и пользователя для подключения по SSH (`ansible_user`):

```ini
[ipaserver]
hw-ad-01.lab.local ansible_host=192.168.0.189 ansible_user=it
```

При необходимости проверьте доступность хоста:

```shell
ansible ipaserver -m ping
```

### 3. Проверьте и скорректируйте переменные

При необходимости измените параметры домена, области Kerberos и DNS в `group_vars/all.yml`:

- `ipaadmin_principal` — имя администратора FreeIPA (по умолчанию `admin`);
- `ipaserver_domain` — DNS-домен (например, `lab.local`);
- `ipaserver_realm` — Kerberos realm в верхнем регистре (например, `LAB.LOCAL`);
- `ipaserver_setup_dns` — настройка встроенного DNS-сервера (`true`/`false`);
- `ipaserver_auto_forwarders` / `ipaserver_forwarders` — внешние DNS-форвардеры (`1.1.1.1`, `8.8.8.8`);
- `ipaserver_no_ntp` — отключить настройку NTP в FreeIPA (`false`, чтобы NTP настраивался).

### 4. Задайте пароли в Ansible Vault

Роль `ipaserver` требует пароли администратора и Directory Manager, которые хранятся в зашифрованном файле `group_vars/vault.yml`:

```yaml
---
ipaadmin_password: "StrongAdminPassword"
ipadm_password: "StrongDirectoryManagerPassword"
```

- Если файла `group_vars/vault.yml` ещё нет, создайте его:

  ```shell
  ansible-vault create group_vars/vault.yml
  ```

- Чтобы изменить значения в существующем файле:

  ```shell
  ansible-vault edit group_vars/vault.yml
  ```

Не удаляйте существующий Vault без резервной копии зашифрованного файла вне репозитория. Если пароль Vault утерян, расшифровать файл нельзя.

### 5. Подготовьте целевой сервер

Запустите плейбук `playbooks/system-baseline.yml`. Он установит `python3-pip`, настроит и включит `chronyd`, задаст часовой пояс UTC, разрешит в `firewalld` доступ по SSH и необходимые сервисы FreeIPA (`ssh`, `dns`, `kerberos`, `kpasswd`, `freeipa-ldap`, `freeipa-ldaps`, `http`, `https`), а также задаст базовое значение `vm.swappiness`:

```shell
ansible-playbook -i inventory/hosts.ini playbooks/system-baseline.yml
```

> Если для `sudo` на удалённом сервере требуется пароль, добавьте флаг `--ask-become-pass` (`-K`).

### 6. Установите сервер FreeIPA

Перед установкой можно выполнить только предварительные проверки: настройки, FQDN и его разрешения на целевом сервере. Роль установки при запуске с тегом `preflight` не выполняется:

```shell
ansible-playbook -i inventory/hosts.ini --ask-vault-pass --tags preflight playbooks/install-server.yml
```

После успешных проверок запустите основной плейбук с запросом пароля от Ansible Vault:

```shell
ansible-playbook -i inventory/hosts.ini --ask-vault-pass playbooks/install-server.yml
```

> Если для `sudo` требуется пароль, добавьте `--ask-become-pass` (`-K`) к соответствующей команде.

После установки можно отдельно проверить статус служб, получить Kerberos-билет администратора и прочитать запись администратора из каталога FreeIPA:

```shell
ansible-playbook -i inventory/hosts.ini --ask-vault-pass --tags postinstall playbooks/install-server.yml
```

Постустановочная проверка использует временный Kerberos-билет и удаляет его после завершения. Пароль администратора из Vault не передаётся аргументами процесса.

## Проверка system baseline с Molecule

На pull request и при изменениях в `freeipa/` тест запускается автоматически в GitHub Actions на отдельной виртуальной машине. Его также можно запустить вручную через вкладку **Actions** → **FreeIPA Molecule** → **Run workflow**. Локальный запуск описан ниже.

Для теста нужны VirtualBox, Vagrant 2.4.9 или новее и Python с `venv`. Включённый в репозиторий Vagrant 2.4.7 не поддерживает VirtualBox 7.2. Скачайте Vagrant 2.4.9 с сайта HashiCorp, проверьте контрольную сумму и установите его в домашний каталог:

```shell
mkdir -p "$HOME/.local/bin"
curl -fsSLo /tmp/vagrant_2.4.9_linux_amd64.zip https://releases.hashicorp.com/vagrant/2.4.9/vagrant_2.4.9_linux_amd64.zip
curl -fsSLo /tmp/vagrant_2.4.9_SHA256SUMS https://releases.hashicorp.com/vagrant/2.4.9/vagrant_2.4.9_SHA256SUMS
grep ' vagrant_2.4.9_linux_amd64.zip$' /tmp/vagrant_2.4.9_SHA256SUMS | (cd /tmp && sha256sum -c -)
unzip -p /tmp/vagrant_2.4.9_linux_amd64.zip vagrant > "$HOME/.local/bin/vagrant"
chmod 0755 "$HOME/.local/bin/vagrant"
export PATH="$HOME/.local/bin:$PATH"
export APPIMAGE_EXTRACT_AND_RUN=1
vagrant --version
```

Создайте отдельное Python-окружение и установите в него Ansible, Molecule и Vagrant-драйвер. Molecule установит коллекции `ansible.posix` и `community.general` из `molecule/default/collections.yml` при запуске теста:

```shell
python3 -m venv .venv
. .venv/bin/activate
python -m pip install -r ../.github/requirements-molecule.txt
bash ../scripts/install-collections.sh
```

Запустите тест из каталога `freeipa/`. Molecule создаст временную Rocky Linux 9 VM, применит baseline и роль backup, повторит настройку для проверки идемпотентности и удалит VM. Verify проверяет таймер, права архива и восстановление содержимого /etc/hosts без записи поверх системных файлов. Сервер FreeIPA целиком в этом сценарии не устанавливается.

```shell
export ANSIBLE_ROLES_PATH="$PWD/../ansible/roles"
VAGRANT_DEFAULT_PROVIDER=virtualbox molecule test
```

## Проверка после установки

1. На сервере FreeIPA проверьте получение билета Kerberos и информацию об администраторе:

   ```shell
   kinit admin
   ipa user-show admin
   ```

2. Откройте веб-интерфейс FreeIPA в браузере по адресу `https://<FQDN-сервера>` (например, `https://hw-ad-01.lab.local`).