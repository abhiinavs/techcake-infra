# node_exporter

Installs Prometheus node_exporter as a systemd service, exposing host metrics
for Month 6's Prometheus to scrape.

## What it does

- Creates a dedicated system user and group `node_exporter` (no login).
- Downloads node_exporter **1.13.1** (linux-amd64) from GitHub, verified against its
  published SHA256 checksum, and installs the binary to `/usr/local/bin`.
- Deploys a systemd unit and starts/enables the `node_exporter` service.
- Opens the metrics port in firewalld.
- Verifies the service answers `http://127.0.0.1:9100/metrics` with HTTP 200.

## Main defaults

| Variable | Default |
| --- | --- |
| `node_exporter_version` | `"1.13.1"` |
| `node_exporter_port` | `9100` |
| `node_exporter_user` / `node_exporter_group` | `node_exporter` |
| `node_exporter_install_dir` | `/usr/local/bin` |
| `node_exporter_listen_address` | `"0.0.0.0"` |

Prometheus (Month 6) will scrape `http://<host>:9100/metrics`.
