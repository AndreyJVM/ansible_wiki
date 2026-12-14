# Развёртывание FreeIPA-сервера на Rocky Linux с помощью Ansible

Инструкция по подготовке хоста на базе Rocky Linux и установке сервера FreeIPA (включая встроенный DNS и NTP) с использованием коллекции `freeipa.ansible_freeipa`.

## Структура каталога

- `ansible.cfg` — локальная конфигурация Ansible (использует `inventory/hosts.ini` по умолчанию).
- `inventory/hosts.ini` — список целевых серверов в группе `[ipaserver]`.
- `group_vars/all.yml` — общие переменные развёртывания (домен, realm, DNS-форвардеры и т. д.).
- `group_vars/vault.yml` — зашифрованные пароли администратора FreeIPA и Directory Manager.
- `playbooks/system-baseline.yml` — подготовка Rocky Linux (установка и настройка `chrony`, `python3-pip`, `firewalld`, настройка времени и `vm.swappiness`).
- `playbooks/install-server.yml` — установка и настройка FreeIPA-сервера ролью `freeipa.ansible_freeipa.ipaserver`.

## Предварительные требования

1. На управляющем узле установлен Ansible и доступны необходимые коллекции.
2. Целевой хост работает под управлением Rocky Linux и удовлетворяет требованиям FreeIPA:
   - настроен корректный FQDN (например, `hw-ad-01.lab.local`);
   - назначен статический IP-адрес и настроено разрешение собственного FQDN (через `/etc/hosts` или DNS);
   - настроен SSH-доступ для пользователя с правами `sudo` (в `group_vars/all.yml` включён `ansible_become: yes`).

> Все команды ниже предполагают запуск из директории `freeipa/`, чтобы Ansible использовал локальный `ansible.cfg`.

## Пошаговая инструкция

### 1. Установите необходимые коллекции Ansible

```shell
ansible-galaxy collection install freeipa.ansible_freeipa ansible.posix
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

- Если вы создаёте файл с нуля (или заменяете существующий `group_vars/vault.yml` на свой):

  ```shell
  rm -f group_vars/vault.yml
  ansible-vault create group_vars/vault.yml
  ```

- Если у вас уже есть пароль от текущего `group_vars/vault.yml` и нужно только изменить значения:

  ```shell
  ansible-vault edit group_vars/vault.yml
  ```

### 5. Подготовьте целевой сервер

Запустите плейбук `playbooks/system-baseline.yml`. Он установит `chrony` и `python3-pip`, настроит и включит службу `chronyd`, откроет в `firewalld` порты FreeIPA (`freeipa-ldap`, `freeipa-ldaps`, `dns`, `kerberos`, `kpasswd`, `http`, `https`) и настроит базовый параметр `vm.swappiness`:

```shell
ansible-playbook -i inventory/hosts.ini playbooks/system-baseline.yml
```

> Если для `sudo` на удалённом сервере требуется пароль, добавьте флаг `--ask-become-pass` (`-K`).

### 6. Установите сервер FreeIPA

Запустите основной плейбук установки с запросом пароля от Ansible Vault:

```shell
ansible-playbook -i inventory/hosts.ini --ask-vault-pass playbooks/install-server.yml
```

> Если для `sudo` также требуется пароль, используйте `--ask-vault-pass --ask-become-pass`.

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

Создайте отдельное Python-окружение и установите в него Ansible, Molecule и Vagrant-драйвер. Molecule установит коллекцию `ansible.posix` из `molecule/default/collections.yml` при запуске теста:

```shell
python3 -m venv .venv
. .venv/bin/activate
python -m pip install ansible-core molecule "molecule-plugins[vagrant]"
```

Запустите тест из каталога `freeipa/`. Molecule создаст временную Rocky Linux 9 VM, применит baseline, проверит его состояние и удалит VM:

```shell
VAGRANT_DEFAULT_PROVIDER=virtualbox molecule test
```

## Проверка после установки

1. На сервере FreeIPA проверьте получение билета Kerberos и информацию об администраторе:

   ```shell
   kinit admin
   ipa user-show admin
   ```

2. Откройте веб-интерфейс FreeIPA в браузере по адресу `https://<FQDN-сервера>` (например, `https://hw-ad-01.lab.local`).