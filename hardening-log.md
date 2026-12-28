# Task 5 Part A — Hardening log

Throwaway AlmaLinux 9 lab instance, hardened by hand on 28 December 2026.
This file is the specification for Part B (automate the same hardening with Ansible).

- Instance: `i-080112940265c98b0`, `t3.micro`, `ap-south-1a`
- Public IP: `13.232.156.211` (DNS `ec2-13-232-156-211.ap-south-1.compute.amazonaws.com`)
- OS: AlmaLinux 9.9 (Chartreuse Bobcat), kernel 5.14.0-741.27.1.el9_9
- Login user: `ec2-user` — **not `almalinux`**. The AlmaLinux AMI from the
  Terraform data lookup (owner 764336703387, `AlmaLinux OS 9*`) provisions the
  key pair for `ec2-user`. Login as `almalinux` is denied even though the key
  pair fingerprint matches; `ec2-user` worked first try.
- SSH key: ed25519, fingerprint
  `SHA256:ohHq/kM6eQu8Z1LZwJtcrzsObhzwCGgW3bBuvt+7DGs` (`crazy@herbie`)
- Created with Terraform (PR #17, merged as `c782ddf`; key pair, security
  group and instance applied by run #83). Security group
  `techcake-dev-hardening-lab-sg` (`sg-004bc4fb4330846ec`) allows SSH (22)
  only from `223.188.164.0/22` (PR #21 — the user's hotspot IP rotates, so a
  single /32 kept breaking; the /22 covers the whole Airtel range seen).

## 1. SSH hardening — keys only, password auth off, root login off

File: `/etc/ssh/sshd_config`

```text
PermitRootLogin no
PubkeyAuthentication yes
PasswordAuthentication no
```

Commands (as `ec2-user` with sudo):

```bash
sudo sed -i 's/^#*PasswordAuthentication.*/PasswordAuthentication no/' /etc/ssh/sshd_config
sudo sed -i 's/^#*PermitRootLogin.*/PermitRootLogin no/' /etc/ssh/sshd_config
sudo sed -i 's/^#*PubkeyAuthentication.*/PubkeyAuthentication yes/' /etc/ssh/sshd_config
sudo sshd -t && echo config-ok
sudo systemctl restart sshd
sudo systemctl is-active sshd
```

Verification: `sshd -t` passed (`config-ok`), `sshd` reported `active`, and a
fresh login from a second terminal succeeded
(`ssh -i C:\Users\crazy\.ssh\id_ed25519 ec2-user@13.232.156.211`, last login
shown) while the first session stayed open. Note: `grep` on `sshd_config`
needs sudo — the file is not readable without it.

## 2. firewalld — on, only needed ports

`firewalld` was **not installed** on the image, so it was installed first:

```bash
sudo dnf install -y firewalld
sudo systemctl enable --now firewalld
sudo firewall-cmd --permanent --add-service=ssh
sudo firewall-cmd --reload
sudo firewall-cmd --list-all
```

The default zone also allowed `cockpit` (port 9090), which is not needed, so
it was removed:

```bash
sudo firewall-cmd --permanent --remove-service=cockpit
sudo firewall-cmd --reload
sudo firewall-cmd --list-services
```

Verification: `firewall-cmd --list-services` shows only
`dhcpv6-client ssh`. `dhcpv6-client` stays because the instance needs it to
keep its network address. A fresh SSH login from a second terminal after the
change succeeded, proving SSH still gets through the firewall.

Why both the security group and firewalld: the security group is a
network-level filter outside the instance (AWS drops traffic before it
reaches the server), while firewalld is a host-level filter inside the OS.
Defence in depth — if one is misconfigured or bypassed, the other still
blocks. The security group decides who can reach the instance at all; the
firewall decides what the operating system itself accepts.

## 3. fail2ban — protecting SSH

Installed from EPEL (see the swap note in section 9):

```bash
sudo dnf install -y epel-release
sudo dnf install -y fail2ban
```

Config file: `/etc/fail2ban/jail.local`

```ini
[sshd]
enabled = true
maxretry = 3
bantime = 10m
findtime = 10m
```

```bash
sudo systemctl enable --now fail2ban
sudo fail2ban-client status sshd
```

Ban triggered with 4 wrong logins from the user's own laptop (user
`wronguser`, which does not exist):

```powershell
1..4 | ForEach-Object { ssh -i C:\Users\crazy\.ssh\id_ed25519 wronguser@13.232.156.211 }
```

Verification (`sudo fail2ban-client status sshd`):

```text
|- Filter
|  |- Currently failed: 1
|  |- Total failed:     4
`- Actions
   |- Currently banned: 1
   |- Total banned:     1
   `- Banned IP list:   223.188.165.231
```

Unban, verified:

```bash
sudo fail2ban-client set sshd unbanip 223.188.165.231
sudo fail2ban-client status sshd   # Currently banned: 0, Banned IP list empty
```

## 4. dnf-automatic — security updates only

```bash
sudo dnf install -y dnf-automatic
```

File: `/etc/dnf/automatic.conf` — changed from the defaults
(`upgrade_type = default`, `apply_updates = no`):

```ini
upgrade_type = security
apply_updates = yes
```

```bash
sudo systemctl enable --now dnf-automatic.timer
sudo systemctl list-timers dnf-automatic.timer --no-pager
```

Verification: `grep -E '^(upgrade_type|apply_updates)' /etc/dnf/automatic.conf`
shows `upgrade_type = security` and `apply_updates = yes`; the timer is
enabled with the next run 15 minutes after setup
(`Mon 2026-12-28 06:03:45 UTC`).

## 5. Persistent systemd journal

The journal was volatile by default, so it was made persistent:

```bash
sudo mkdir -p /var/log/journal
sudo systemd-tmpfiles --create --prefix /var/log/journal
sudo systemctl restart systemd-journald
sudo journalctl --disk-usage
```

Verification: `/var/log/journal` exists (`root systemd-journal`), and
`journalctl --disk-usage` reports `Archived and active journals take up 2.3M`.

## 6. journalctl — one service, last boot, errors only, time window, failed logins

```bash
sudo journalctl -u sshd -b --no-pager | tail -3
sudo journalctl -p err -b --no-pager | tail -3
sudo journalctl --since "30 minutes ago" -u sshd --no-pager | tail -3
sudo journalctl -u sshd --no-pager | grep -i "invalid user" | tail -5
```

Observed output (abridged):

```text
--- sshd this boot ---
Dec 28 05:43:32 ... sshd-session[17651]: Invalid user wronguser from 223.188.165.231 port 39712
--- errors only ---
Dec 28 05:36:32 ... kernel: Out of memory: Killed process 16617 (dnf) ...
Dec 28 05:37:04 ... kernel: Out of memory: Killed process 16640 (dnf) ...
--- failed SSH logins ---
Dec 28 05:43:30 ... sshd-session[17647]: Connection reset by invalid user wronguser 223.188.165.231 port 39730 [preauth]
Dec 28 05:43:31 ... sshd-session[17649]: Invalid user wronguser from 223.188.165.231 port 39738
Dec 28 05:43:32 ... sshd-session[17651]: Invalid user wronguser from 223.188.165.231 port 39712
```

Note: searching for `failed` finds nothing — sshd logs these attempts as
`Invalid user`, not `failed`. The OOM lines are the proof that `dnf` was
killed by out-of-memory (see section 9).

## 7. logrotate — /var/log/techcake/

Rule file: `/etc/logrotate.d/techcake`

```text
/var/log/techcake/*.log {
    daily
    rotate 7
    compress
    missingok
    notifempty
    create 0640 root root
}
```

```bash
sudo mkdir -p /var/log/techcake
echo "test log line $(date)" | sudo tee /var/log/techcake/app.log
sudo logrotate -f /etc/logrotate.d/techcake
ls -l /var/log/techcake/
```

Verification (forced rotation): the original log was compressed to
`app.log.1.gz` (66 bytes) and a fresh empty `app.log` was created.

## 8. healthcheck.sh — systemd timer every 5 minutes, logging to the journal

Script: `/usr/local/bin/healthcheck.sh` (executable). It reports disk usage,
memory usage, load average and failed systemd units, and exits non-zero if
disk usage is over 80% or any unit has failed.

```bash
#!/bin/bash
DISK_USE=$(df / | awk 'NR==2 {print $5}' | tr -d '%')
MEM_USE=$(free | awk '/Mem:/ {printf "%.0f", $3/$2*100}')
LOAD=$(cut -d' ' -f1 /proc/loadavg)
FAILED=$(systemctl --failed --no-legend | wc -l)
echo "healthcheck: disk=${DISK_USE}% mem=${MEM_USE}% load=${LOAD} failed_units=${FAILED}"
if [ "$FAILED" -gt 0 ]; then
  echo "healthcheck: FAILED - $FAILED failed systemd units"
  systemctl --failed --no-legend
  exit 1
fi
if [ "$DISK_USE" -gt 80 ]; then
  echo "healthcheck: FAILED - disk usage ${DISK_USE}% over 80%"
  exit 1
fi
echo "healthcheck: OK"
exit 0
```

Service: `/etc/systemd/system/healthcheck.service`

```ini
[Unit]
Description=Techcake health check
[Service]
Type=oneshot
ExecStart=/usr/local/bin/healthcheck.sh
```

Timer: `/etc/systemd/system/healthcheck.timer`

```ini
[Unit]
Description=Run healthcheck every 5 minutes
[Timer]
OnBootSec=1min
OnUnitActiveSec=5min
[Install]
WantedBy=timers.target
```

```bash
sudo systemctl daemon-reload
sudo systemctl enable --now healthcheck.timer
sudo systemctl start healthcheck.service
sudo journalctl -u healthcheck --no-pager | tail -5
```

Verification (journal):

```text
Dec 28 05:52:07 ... healthcheck.sh[18012]: healthcheck: disk=25% mem=47% load=0.00 failed_units=0
Dec 28 05:52:07 ... healthcheck.sh[18012]: healthcheck: OK
Dec 28 05:52:07 ... systemd[1]: Finished Techcake health check.
```

## 9. SELinux — enforcing throughout

SELinux was already `Enforcing` on the fresh image and was never changed:

```bash
getenforce          # Enforcing
sudo sestatus | head -3   # SELinux status: enabled
```

Verified at the start of the session and again at the end.

## 10. Notes and gotchas (for Part B)

- **t3.micro has 1 GB RAM.** `dnf install fail2ban` was killed twice by the
  OOM killer (`Out of memory: Killed process ... (dnf)` in the journal).
  Fix used here: a 1 GB swap file, created before retrying:
  `sudo fallocate -l 1G /swapfile && sudo chmod 600 /swapfile &&
  sudo mkswap /swapfile && sudo swapon /swapfile`. After that the install
  succeeded. Part B should either add swap or use a larger instance type
  for package installs.
- **PowerShell `~` does not expand for `ssh`/`ssh-keygen`.** On the Windows
  machine, always use the full key path
  `C:\Users\crazy\.ssh\id_ed25519` — `~/.ssh/id_ed25519` is not found.
- **The AMI's default user is `ec2-user`, not `almalinux`.** Part B's
  Ansible inventory and playbook must connect as `ec2-user`.
- **The user's IP rotates** (hotspot on/off). The lab security group uses
  `223.188.164.0/22`, not a single /32.
- **fail2ban's first status check can fail** with `Failed to access socket
  path` if the client runs before the server has created its socket —
  wait a moment and retry; the service itself was running.
- **`sshd_config` is not readable without sudo**, and `sshd` uses the first
  matching directive, so duplicate lines must agree.

## Status

Part A complete on 28 December 2026. Remaining: destroy this instance
(remove the lab resources from `environments/dev/main.tf` and apply).
