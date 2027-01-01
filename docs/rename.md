# Rename checklist

Target repository name: `ansible-infrastructure`. Renaming the remote is a separate operation.

1. Verify the latest main runs of Ansible checks and FreeIPA Molecule. Keep required job names `checks` and `molecule`. Confirm there are no unmerged changes in the two inventories.
2. Change the repository name in GitHub settings. Update the two workflow badges and their links in README.md, portfolio links and any pinned project references.
3. In each existing clone run the commands below. Choose the SSH URL if the clone uses SSH.

```bash
git remote set-url origin https://github.com/AndreyJVM/ansible-infrastructure.git
git fetch origin
git remote -v
git grep -n ansible_wiki -- README.md README.ru.md .github docs
```

4. Confirm both workflows can be dispatched, inspect branch rules and Dependabot, and verify the repository from a fresh clone. Check the old URL redirect before sharing the new address.

The former Vagrant ZIP and host-specific inventory remain in previous commits. Removing files from the current tree does not rewrite history.
