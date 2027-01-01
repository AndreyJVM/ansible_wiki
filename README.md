<div align="center">

# Ansible Infrastructure

**English** · [Русский](README.ru.md)

[![Ansible checks](https://github.com/AndreyJVM/ansible_wiki/actions/workflows/ansible-checks.yml/badge.svg?branch=main)](https://github.com/AndreyJVM/ansible_wiki/actions/workflows/ansible-checks.yml)
[![Rocky Linux Molecule](https://github.com/AndreyJVM/ansible_wiki/actions/workflows/freeipa-molecule.yml/badge.svg?branch=main)](https://github.com/AndreyJVM/ansible_wiki/actions/workflows/freeipa-molecule.yml)
[![Ansible Core](https://img.shields.io/badge/ansible--core-2.21.7-596675)](.github/requirements-ansible.txt)

**Provision a Linux web host, verify its services and test recovery.**

[Quick start](#quick-start) · [Deployment checks](#deployment-checks) · [Operations](docs/operations.md) · [FreeIPA](freeipa/README.md)

</div>

```mermaid
flowchart LR
    I[Inventory and group variables] --> S[site.yml]
    S --> B[Linux baseline]
    B --> D[Docker Engine and Compose]
    D --> N[Nginx virtual host]
    N --> A[Scheduled local backups]
    A --> V[Service and HTTP checks]
    A --> R[CI restore comparison]
```

## Quick start

Use a fresh Ubuntu or Debian host with systemd, Python 3, SSH and sudo. Start from the repository root on a controller with Python 3.12. Verify the server host key before connecting.

```bash
python3.12 -m venv ansible/.venv
source ansible/.venv/bin/activate
python -m pip install -r .github/requirements-ansible.txt
bash scripts/install-collections.sh
cd ansible
inv=inventories/development/hosts.yml
cp -n inventories/development/hosts.example.yml "$inv"
```

Edit the example address and SSH user in the local file. Review the targets before applying changes. Append `-K` if sudo requires a password.

```bash
ansible-playbook -i "$inv" playbooks/site.yml --list-hosts
ansible-playbook -i "$inv" playbooks/site.yml
ansible-playbook -i "$inv" playbooks/verify.yml
```

[site.yml](ansible/playbooks/site.yml) processes one host at a time. The [development inventory](ansible/inventories/development/group_vars/infrastructure/main.yml) serves HTTP on port 8080. Production uses port 80 and requires explicit confirmation. Configure TLS and firewall rules separately. See [deployment and recovery](docs/operations.md) before targeting existing hosts.

## Deployment checks

| Environment | What runs | Evidence |
| --- | --- | --- |
| Ubuntu 24.04 runner | [Full deployment](scripts/check-site.sh) twice | Zero changes on the second run, Docker and Compose respond, HTTP content matches, a restored page matches the source |
| Rocky Linux 9 VM | [Molecule](freeipa/molecule/default) with VirtualBox | Baseline, firewall, time sync, kernel tuning, backup timer, archive permissions and restored file contents |
| FreeIPA server | [Separate installation](freeipa/playbooks/install-server.yml) | CI checks syntax with temporary Vault data. A full identity server is outside this scenario. |

## Roles

- [Linux baseline](ansible/roles/linux_baseline) configures packages, time zone and NTP.
- [Docker](ansible/roles/docker) installs the engine and plugins from the Docker APT repository.
- [Nginx](ansible/roles/nginx) deploys a static site and validates configuration before reload.
- [Backup](ansible/roles/backup) schedules private local archives with retention. Keep a separate off-host copy for disaster recovery.

For a smaller first exercise, use the [test VPS guide](README.ru.md) or the [Vagrant lab](vagrant/README.md).
