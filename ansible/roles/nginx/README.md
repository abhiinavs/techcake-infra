# nginx role

nginx reverse proxy for Jenkins, with a Let's Encrypt certificate via certbot.

The role installs nginx, writes the reverse-proxy server block for Jenkins
(listening on localhost only), enables and starts nginx, and — when
`letsencrypt_enabled` is true — installs certbot and obtains a certificate
for `jenkins_hostname`.

## Defaults

- `jenkins_hostname`: `jenkins-tc-2026-0053.nixlabs.in`
- `jenkins_http_port`: `8080`
- `letsencrypt_enabled`: `false` — stays false until DNS points at the new
  instance; certbot can only issue a certificate after the DNS name points
  at it.

The Let's Encrypt email (`vault_letsencrypt_email`) is not defined here;
it lives in `group_vars/vault.yml` and is referenced exactly as in the
original playbook.

## Single-template design

There is one template, `templates/jenkins.conf.j2`, with an if/else on
whether the certificate exists (`nginx_cert_exists`): if a certificate
exists it renders the HTTPS block (port 80 redirects to HTTPS, port 443
serves Jenkins with the certificate); otherwise it renders the HTTP-only
block. The role renders the template once before certbot and again after
it, passing the freshly checked certificate state each time. That way the
HTTP config never overwrites the HTTPS config once a cert exists — if no
cert exists the re-render is byte-identical and changes nothing, and if
certbot just created one the render flips HTTP-only to HTTPS once. The
playbook therefore owns the config and re-runs are idempotent (zero
changes).
