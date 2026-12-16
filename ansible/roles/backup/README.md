# Local backup role

Creates compressed local archives of configured paths and schedules them with
a persistent systemd timer. Archives are created with restrictive permissions,
written atomically, and old archives are removed according to the retention
period. The backup script refuses to archive a source that overlaps its
destination.

This role provides local copies only. A backup on the same host is not
protection against host or disk loss; copy important archives to separate
storage and test recovery procedures.

The role requires a systemd target and privilege escalation (`become: true`).

## Variables

| Variable | Default | Description |
| --- | --- | --- |
| `backup_source_paths` | `[/etc]` | Absolute files/directories to archive |
| `backup_destination_directory` | `/var/backups/ansible` | Local archive directory |
| `backup_retention_days` | `14` | Remove archives older than this many days |
| `backup_schedule` | `*-*-* 02:00:00` | systemd `OnCalendar` expression |
| `backup_timer_enabled` | `true` | Enable and start the systemd timer |
| `backup_systemd_unit_directory` | `/etc/systemd/system` | Unit-file directory |
| `backup_script_path` | `/usr/local/sbin/ansible-local-backup` | Installed backup script |

Archives contain paths relative to `/`, so restore with `tar -xzf archive.tar.gz
-C /` after inspecting the archive and choosing the desired restore procedure.

## Example

```yaml
- name: Schedule configuration backups
  hosts: linux_servers
  become: true
  roles:
    - role: backup
      vars:
        backup_source_paths:
          - /etc
          - /srv/application/config
        backup_destination_directory: /var/backups/ansible
        backup_retention_days: 30
        backup_schedule: "*-*-* 01:30:00"
```

## Test

The integration test writes only under a temporary directory, validates the
generated systemd units, creates an archive, restores it, and checks retention:

```shell
cd ansible
ansible-playbook -i roles/backup/tests/inventory roles/backup/tests/test.yml
```

GitHub Actions runs this test on a fresh Ubuntu runner.
