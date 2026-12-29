# hardening

Ansible role for the Task 5 Part B Jenkins server, automating the Part A
hardening log (`hardening-log.md`): SSH hardening (keys only, no password
auth, no root login), firewalld (only ssh, http, https), fail2ban for SSH,
a persistent systemd journal, logrotate for `/var/log/techcake/`, a
healthcheck script run by a systemd timer every 5 minutes, and SELinux
enforcing.

## Defaults

- `firewall_services`: `[ssh, http, https]`
- `fail2ban_maxretry`: `3`
- `fail2ban_bantime`: `10m`
- `fail2ban_findtime`: `10m`
- `healthcheck_disk_threshold`: `80` (healthcheck fails if disk use goes over this percent)

## Manual steps (stay manual)

Two checks from Part A are deliberately not automated, and stay that way:

- The journalctl queries from Part A section 6 (sshd this boot, errors
  only, last 30 minutes, failed logins) — run them by hand after the run.
- The forced logrotate test (`logrotate -f`) — forcing a rotation on
  every run would keep rotating the logs, so test it once by hand.
