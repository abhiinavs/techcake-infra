# Docker role

Installs Docker CE from the official Docker repo and adds the deploy user
(`deploy_user`, defined in the base role's defaults) to the `docker` group
so it can run Docker.

## Defaults

- `docker_repo_url` — URL of the Docker CE repo file
  (`https://download.docker.com/linux/centos/docker-ce.repo`).
- `docker_packages` — packages installed: `docker-ce`, `docker-ce-cli`,
  `containerd.io`, `docker-compose-plugin`.
