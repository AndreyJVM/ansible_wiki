# Linux baseline role

Configures a small common baseline on Debian, Ubuntu and Rocky Linux:

- installs `ca-certificates`, `curl`, `chrony` and `tzdata`;
- sets the system timezone;
- configures the supplied NTP pools and enables the chrony service.

The play that includes the role must use privilege escalation (`become: true`).
The `community.general` collection is required for the timezone module.

## Variables

| Variable | Default | Description |
| --- | --- | --- |
| `linux_baseline_timezone` | `UTC` | System timezone |
| `linux_baseline_packages` | `ca-certificates`, `curl`, `chrony` | Packages to install |
| `linux_baseline_ntp_servers` | `0.pool.ntp.org`, `1.pool.ntp.org`, `2.pool.ntp.org` | NTP pool hosts |

## Example

```yaml
- name: Configure common Linux settings
  hosts: linux_servers
  become: true
  roles:
    - role: linux_baseline
      vars:
        linux_baseline_timezone: Europe/Berlin
```

## Test

The integration test installs packages and changes timezone/NTP configuration
on the local host. Run it only on an ephemeral test machine:

```shell
cd ansible
ansible-playbook -i roles/linux_baseline/tests/inventory roles/linux_baseline/tests/test.yml
```
