#!/usr/bin/env bash
set -euo pipefail
if [[ ${GITHUB_ACTIONS:-} != true || ${RUNNER_ENVIRONMENT:-} != github-hosted ]]; then
  echo "Run only on a disposable GitHub-hosted runner." >&2
  exit 1
fi
cd "$(dirname "$0")/../ansible"
export ANSIBLE_NOCOLOR=1 ANSIBLE_STDOUT_CALLBACK=default
inventory=inventories/ci/hosts.ini
log=$(mktemp)
trap 'rm -f "$log"' EXIT
# The production guard must fail before any managed changes.
if ansible-playbook -i "$inventory" playbooks/site.yml -e site_environment=production --check > "$log" 2>&1; then
  echo "Deployment unexpectedly passed without production confirmation." >&2
  exit 1
fi
grep -q "Production deployment requires confirm_production=true" "$log"
ansible-playbook -i "$inventory" playbooks/site.yml
ansible-playbook -i "$inventory" playbooks/site.yml | tee "$log"
grep -Eq '^localhost[[:space:]]*:.*changed=0[[:space:]]+unreachable=0[[:space:]]+failed=0' "$log"
ansible-playbook -i "$inventory" playbooks/verify.yml
archive=$(sudo /usr/local/sbin/ansible-local-backup)
test -n "$archive"
sudo tar -xOzf "$archive" var/www/ansible-managed/index.html | cmp - /var/www/ansible-managed/index.html
echo "Second run changed=0. HTTP, Docker, Compose, timer and restored index verified." >> "$GITHUB_STEP_SUMMARY"
