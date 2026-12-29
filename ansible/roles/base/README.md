# base

Sets up the foundation of the Jenkins server:

- Creates and enables a 1 GB swap file (`/swapfile`), so package installs
  do not get killed by the OOM killer on a small instance.
- Updates all packages, installs `dnf-automatic` and EPEL, and enables the
  `dnf-automatic.timer` so security updates are applied automatically.
- Creates the `deploy` user (Abhinav's non-root user, in the `wheel` group
  for sudo) and adds his SSH key to it.

## Defaults

- `swap_size: 1G` — size of the swap file.
- `deploy_user: deploy` — the non-root deploy user.
- `deploy_user_ssh_key` — the SSH public key added to the deploy user.
