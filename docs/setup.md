## Setup

This document covers the provisioning, hardening and configuration of the VPS and Cowrie honeypot

## Hosting decision

I decided not to host the honeypot through my home router. This service is designed to attract internet-wide scanning and would expose my home IP while putting unecessary traffic on my home connection.

Instead, I used a small disposable cloud VPS. This keeps the honeypot seperate from my home network and means the instance can be destroyed and rebuilt without affecting my own equipment.

I chose Oracle Cloud's Always Free tier for this project.

## Provisioning

My first attempt used `VM.Standard.A1.Flex` an Ampere-based ARM instance. Provisioning failed with  an "out of capacity" error in the Melbourne availability domain, which is a known, common issue with Oracle's free ARM tier. I switched to `VM.Standard.E2.1.Micro`, an AMD-based shape listed under the legacy shapes, and it provisioned successfully.

![Instance created](../screenshots/instance_created.png)

Image: The instance runs Ubuntu 22.04 rather than the default Oracle Linux image because Cowrie's documentation and tooling assume a Debian and Ubuntu base.

![Public IP allocated](../screenshots/public-ip-allocated.png)

## Hardening the VPS 

I secured the underlying VPS before installing Cowrie. I did this because the intention was to expose the honeypot service, not the host's administrative services.

## Moving administrative SSH

The host's real SSH service was moved from port 22 to port 2222. This leaves port 22 available for  Cowrie's fake SSH service, which is important because SSH scanners commonly connect to the standard port. Real administrative access was moved to port 2222, with password authentication disabled, leaving key-based authentication as the management method.

![SSH management ingress rule for port 2222](../screenshots/ssh_management_ingress_port_22.png)

![Confirming the new SSH banner/version after hardening](../screenshots/improved_version_details.png)

## Updating both firewall layers

There are two seperate firewalls layers to account for:
1. Oracle Cloud's Network Security Group (attached to the instance's virtual network interface).
2. The instance's own iptables rules.

`ufw` was inactive by default, but that did not mean the host had no firewall rules. Existing iptables rules outside of it still applied. 

I added an inbound rule for TCP port 2222 in the Oracle Cloud network Security Group. On the VPS I added an iptables ACCEPT rule ahead of the existing catch-all REJECT rule. I then saved the host firewall configuration using `iptables-persistent` so the change would survive a reboot.

![iptables rule for port 2222](../screenshots/iptables_ssh_port_22_2222_rule.png)

![Rule saved persistently with netfilter-persistent](../screenshots/new_iptables_rule_saved_with_netfilter.png)

## Updating packages

The system packages were updated before installing Cowrie or other project software.

![apt update / apt upgrade](../screenshots/apt_update__apt_upgrade.png)

![Confirmed SSH access on the new admin port](../screenshots/successful_ssh_access_from_admin.png)


## Installing Cowrie

I ran Cowrie using the `cowrie/cowrie` Docker image rather than installing it directly on the host. Docker keeps the honeypot process seperate from the host's normal services. It also allows the log, configuration and fake filesystem directories to be mounted from the host, so the data remains available if the container is recreated.

The initial container was started with:

```
docker run -d --name cowrie \
  -p 22:2222 -p 23:2223 \
  -e COWRIE_TELNET_ENABLED=true \
  -e COWRIE_HONEYPOT_HOSTNAME=ssh-gateway02 \
  --restart unless-stopped \
  -v ~/cowrie-logs:/cowrie/cowrie-git/var/log/cowrie \
  -v ~/cowrie-config:/cowrie/cowrie-git/etc \
  -v ~/cowrie-honeyfs:/honeyfs \
  cowrie/cowrie
```

The port mappings expose Cowrie's SSH and Telnet services on the VPS's standard ports and the container handles those connections internally on ports 2222 and 2223.

The first successful connection confirmed that the container was running and accepting connections.

![First successful Cowrie session](../screenshots/first_cowrie_test.png)

![iptables rule for port 23](../screenshots/iptables_telnet_port_23_rule.png)

## Enabling Telnet access

Telnet required its own inbound firewall rule. I added TCP port 23 to the Oracle Cloud Network Security Group and added a coresponding iptables ACCEPT rule ahead of the catch-all REJECT rule.

![Telnet ingress rule](../screenshots/telnet_ingress_port_23.png)

## Customising the honeypot

The default Cowrie environment worked fine but it contained details that could make the system look artificial or internally inconsistent.

**Consistent system identity**
The hostname, kernel information returned by uname and SSh identification banner were changed to match a Debian 12 style system. The aim was to avoid obvious information inconsistencies returned from different commands.

![Hostname after customisation](../screenshots/improved_honeypot_name_ssh-gateway02.png)

**Changing the reported network address**
By default, commands such as `ifconfig` and `ip a` reported the actual internal Docker address. A 172.17.x.x address is commonly associated with Docker's default bridge network and can make the container environment more obvious.

I changed`internet_facing_ip` in `cowrie.cfg`, under `[honeypot]` and set it to a private address that fitted the fake system's configuration. This changes the address that Cowrie reports to an attacker, it does not change the VPS's network configuration.

![Before/after: internet_facing_ip config](../screenshots/changing_internet_facing_ip_config.png)

![ifconfig showing the corrected, non-Docker address](../screenshots/ifconfig_eth0_result.png)

**Login behaviour** 
Cowrie's default login behaviour accepts almost any username or password, which is useful for initial testing, but makes the system appear less convincing as a representation of a poorly secured server.

I replaced the default login database with a curated `userdb.txt` file. It allows only a small selection of deliberately weak credentials and rejects selected fingerprinting probes and other credentials.

This gives the honeypot a more controlled and realistic login policy while still allowing some sessions to progress beyond authentication.

![userdb.txt: curated credentials, deny-by-default](../screenshots/cowrie-config_hardening_credentials_for_probes.png)

**Filesystem details** 
I used Cowrie's `contents_path` mechanism to override selected files in its fake filesystem, these changes included:
- A more plausible .bashrc.
- An `/etc/os-release` file consistent with the Debian 12 system identity.
- An `/etc/passwd` file containing a believable human user and service account.

![Customised /etc/passwd](../screenshots/more_realistic_etc-passwd.png)

One issue that took some investigation was that an override placed at `/etc/os-release` did not take effect; In Cowrie's bundled filesystem that path is a symlink to `/usr/lib/os-release`. Cowrie's override matching does not follow the symlink, so I had to place the override a tthe target path instead.


## Log and download storage

Cowrie's logs are stored on the host through the DOcker volume mount. Its `logtype = rotating` configuration handles log rotation, which prevents the active JSON log from growing indefinitely.

I also mounted a host directory for downloaded files, seperate from the fake filesystem: Cowrie emulates shell commands, but it can also retrieve files requested through supported download commands and save them for samples analysis.

The download directory is mounted ao captured files persist across container recreation. A 10 MB per-file limit was configured to reduce the risk of large downloads the consuming the VPS's storage.

The directory permissions must allow the Cowrie process inside the container to write to the mounted host directory. A permissions mismatch initially prevented captures from captures being saved, I corrected the ownership and permissions and restarted the container.

## Log analysis

I wrote `scripts/cowrie-analyze.sh` to summarise the JSON logs. It currently reports session counts, source IPs, protocols, usernames and passwords, successful logins, session durations, commands and download events.

My test-connection IP is stored in `~/.cowrie_my_ip` outside the repository. The script reads this value and redacts it from the output so that my home IP is not accidentally included in published analysis.
