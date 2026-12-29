# jenkins

Installs Jenkins with Java 21 on AlmaLinux 9 (EL 9) and binds it to
localhost only (127.0.0.1). The outside world reaches Jenkins through the
nginx reverse proxy, never directly on port 8080.

## Defaults

- `jenkins_java_package`: `java-21-openjdk`
- `jenkins_repo_url`: `https://pkg.jenkins.io/redhat-stable/jenkins.repo`
- `jenkins_signing_key_url`: `https://pkg.jenkins.io/redhat-stable/jenkins.io-2023.key`
- `jenkins_listen_address`: `"127.0.0.1"`
