# Vagrant lab

This optional [Vagrantfile](Vagrantfile) starts five VirtualBox machines with 2 GiB RAM each. It uses the legacy Ubuntu Focal box. The Rocky Linux Molecule test is a separate single-VM lab.

Install VirtualBox and Vagrant from their official distributions. See the [Linux setup](../freeipa/README.md) for the checksum-verified Vagrant installation. No installer is needed in this repository.

Review the forwarded ports 2223–2227 and the private network before starting. The lab reads your public key from ~/.ssh/id_rsa.pub and installs it for vagrant and root on each VM. Use an isolated lab environment. From this directory run the following.

```bash
vagrant validate
vagrant up server1
vagrant ssh server1
vagrant halt server1
```
