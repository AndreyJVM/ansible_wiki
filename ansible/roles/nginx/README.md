# Nginx role

Installs Nginx on Debian and Ubuntu, deploys a managed virtual host and a
simple index page, validates changed configuration, then reloads Nginx.
The role does not change firewall rules.

The including play must use privilege escalation (`become: true`).

## Variables

| Variable | Default | Description |
| --- | --- | --- |
| `nginx_site_server_name` | `localhost` | `server_name` for the managed virtual host |
| `nginx_site_listen_port` | `80` | TCP port for the site |
| `nginx_site_root` | `/var/www/ansible-managed` | Document root |
| `nginx_site_content` | `Managed by Ansible` | Content written to `index.html` |

## Example

```yaml
- name: Configure a web server
  hosts: web_servers
  become: true
  roles:
    - role: nginx
      vars:
        nginx_site_server_name: www.example.test
        nginx_site_listen_port: 8080
        nginx_site_content: "Hello from Ansible\n"
```

## Test

The integration test installs Nginx and configures port 80 on the local host.
Run it only on an ephemeral test machine:

```shell
cd ansible
ansible-playbook -i roles/nginx/tests/inventory roles/nginx/tests/test.yml
```

GitHub Actions runs this test on a fresh Ubuntu runner.
