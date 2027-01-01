# Deployment and recovery

Run commands from `ansible/` with the controller environment active. Always pass one inventory file. Passing an inventory directory may include the example hosts. The CI inventory targets the controller and is reserved for an ephemeral GitHub runner.

## Production

Start with a dedicated host. The roles manage package repositories, service configuration, the Nginx site and systemd units. Review existing files and take a snapshot before adopting an existing server. Set host-specific addresses and the SSH user in the ignored inventory. Review ports and paths in [production defaults](../ansible/inventories/production/group_vars/infrastructure/main.yml).

```bash
inv=inventories/production/hosts.yml
cp -n inventories/production/hosts.example.yml "$inv"
```

Edit the copy before connecting. Set the real DNS name in `inventories/production/group_vars/infrastructure/local.yml`. Use Ansible Vault for secrets. Verify the planned target and start with one host.

```bash
ansible-playbook -i "$inv" playbooks/site.yml --list-hosts
ansible-playbook -i "$inv" playbooks/site.yml --limit production01 -e confirm_production=true
ansible-playbook -i "$inv" playbooks/verify.yml --limit production01
```

Use the chosen inventory alias in place of production01 if renamed. Reapply unchanged inputs and check for zero changes. A refreshed package cache or real drift can cause changes. The play stops on a failed host. Correct the failure before running again. It does not revert completed operations. Use `--tags baseline`, `docker`, `nginx` or `backup` for targeted maintenance after the full setup.

## Local recovery drill

The default schedule is 02:00 server time. The site profile archives /etc/nginx and the managed document root. It does not capture Docker volumes or databases. Check that a current archive exists before relying on the timer. On the managed server, run the following in Bash.

```bash
set -eo pipefail
systemctl status ansible-local-backup.timer --no-pager
archive=$(sudo /usr/local/sbin/ansible-local-backup)
test -n "$archive"
sudo tar -tzf "$archive"
sudo tar -xOzf "$archive" var/www/ansible-managed/index.html | cmp - /var/www/ansible-managed/index.html
```

The comparison streams a single member to stdout and leaves the active site unchanged. Adapt the path for a custom site root. An empty archive variable can indicate another active backup. To recover after loss, select an independently verified backup, extract into an isolated directory and review content and ownership before replacing files. Validate with `sudo nginx -t` before reloading. Reconcile changes with inventory variables before another deployment.
