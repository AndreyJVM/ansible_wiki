# Docker role

Installs Docker Engine from Docker's official APT repository and enables the
Docker service on Debian and Ubuntu hosts.

## Requirements

- Ansible running on a Debian or Ubuntu target.
- The target has a supported CPU architecture and internet access.
- The play that includes this role uses privilege escalation (`become: true`).

## Role variables

| Variable | Default | Description |
| --- | --- | --- |
| `docker_packages` | Docker Engine, CLI, containerd, Buildx and Compose plugins | Packages to install |
| `docker_users` | `[]` | Existing users to add to the `docker` group |
| `docker_apt_keyring_path` | `/etc/apt/keyrings/docker.asc` | Path for Docker's repository signing key |
| `docker_apt_repository_url` | Docker's repository for the target distribution | Override the APT repository URL if needed |

The role maps common Ansible architecture names to Docker's APT repository
architecture names and fails before installation for unsupported platforms.

## Example

```yaml
- name: Install Docker
  hosts: docker_hosts
  become: true
  roles:
    - role: docker
      vars:
        docker_users:
          - deploy
```

Membership in the `docker` group grants root-equivalent access to the host.
Only add trusted users.

## Test

The integration test playbook installs Docker on the current host and verifies
that the daemon responds; use it only on an ephemeral test machine:

```shell
cd ansible
ansible-playbook -i roles/docker/tests/inventory roles/docker/tests/test.yml
```

GitHub Actions runs this test on a fresh Ubuntu runner.
