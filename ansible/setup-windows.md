# Task 5 Part B — setup on your Windows machine

Ansible does not run on Windows directly. You run it from WSL (Linux inside Windows). These are the steps, one at a time. Paste the output back to Jarvis if any step fails.

## Before you start

- The Jenkins Terraform (Part B infra) must be applied first, so the new instance exists and is tagged `Role=jenkins`. The playbook finds it by that tag — no IP is typed anywhere.
- **DNS is not added yet.** `jenkins-tc-2026-0053.nixlabs.in` does not exist yet — the tutor must add the record pointing at the new server (43.205.99.218). The OLD Track 3 Jenkins lives at `jenkins.tc-2026-0053.nixlabs.in` (198.18.35.24). The playbook skips the certificate step until DNS points at the new server. Everything else runs fine before that.
- **Instance size — read this.** Part A ran on a 1 GB `t3.micro` and `dnf` kept getting killed for lack of memory. The playbook adds a 1 GB swap file first, like Part A did. But Jenkins + Docker together need more than 1 GB. A `t3.small` (2 GB) or `t3.medium` (4 GB) is a safer size for Jenkins. This is a decision for you — the playbook does not pick the size.

## Step 1 — Install WSL2 + Ubuntu

1. Open PowerShell **as Administrator** (right-click PowerShell > Run as administrator).
2. Run: `wsl --install -d Ubuntu`
3. Restart your computer when it asks.
4. Open Ubuntu from the Start menu. It asks you to pick a username and password. Remember them — that password is your sudo password inside Ubuntu.

## Step 2 — Install Ansible inside Ubuntu

Open the Ubuntu window and run these, one line at a time:

```bash
sudo apt update && sudo apt install -y python3-pip
pip3 install --user ansible boto3
echo 'export PATH="$HOME/.local/bin:$PATH"' >> ~/.bashrc
source ~/.bashrc
ansible --version
```

The last line should print an Ansible version. If it says "command not found", close Ubuntu, open it again, and try `ansible --version` once more.

Then install the two collections the playbook needs:

```bash
ansible-galaxy collection install amazon.aws ansible.posix
```

## Step 3 — AWS credentials

Ansible needs to talk to AWS to find the Jenkins instance by its tag. It uses the same AWS account you use in the console.

1. In Ubuntu, run: `aws configure` — wait, `aws` may not be installed. Run this first:
   ```bash
   pip3 install --user awscli
   ```
2. Then run: `aws configure`
3. It asks for four things. Use **your own** keys from the AWS console (IAM > your user > Security credentials > Create access key). Never share them with anyone, and never paste them into a chat.
   - AWS Access Key ID: your key
   - AWS Secret Access Key: your secret
   - Default region name: `ap-south-1`
   - Default output format: `json`
4. Test it: `aws ec2 describe-instances --region ap-south-1 --query 'Reservations[].Instances[].Tags' --output table`
   You should see your instances. If it errors, the keys are wrong or not set.

## Step 4 — Your SSH key

Your key is already on your Windows machine at `C:\Users\crazy\.ssh\id_ed25519`.

Inside Ubuntu, that same file is at `/mnt/c/Users/crazy/.ssh/id_ed25519`. You do not need to copy it. The inventory file already points there.

Check it works:

```bash
ls -l /mnt/c/Users/crazy/.ssh/id_ed25519
```

You should see the file listed. If it says "No such file", the key is somewhere else — tell Jarvis the real path.

## Step 5 — Get the playbook files

Get the `ansible/` folder from the repo onto your machine (clone the repo, or copy the folder). Then, inside Ubuntu:

```bash
cd ~/techcake-infra/ansible
```

(Change the path if you put the folder somewhere else.)

## Step 6 — Secrets (ansible-vault)

The playbook needs one secret later: the email for the Let's Encrypt certificate. You do not need it until DNS moves, so you can skip this step for the first run.

When you are ready:

```bash
ansible-vault create group_vars/vault.yml
```

It asks for a vault password — pick one and remember it. An editor opens. Paste the lines from the `vault.yml` file (the file already has the instructions inside it), fill in your email, save and close.

After that, add `--ask-vault-pass` to every playbook run, and type the vault password when asked.

**Never commit the vault password or your AWS keys to git.**

## Step 7 — The three runs

Run these from the `ansible/` folder in Ubuntu, in this order.

**Run 1 — dry run (changes nothing, shows what would happen):**

```bash
ansible-playbook -i inventory.aws_ec2.yml site.yml --check
```

**Run 2 — for real:**

```bash
ansible-playbook -i inventory.aws_ec2.yml site.yml
```

This takes a while (it updates all packages and installs Jenkins and Docker). If a task fails, paste the error back to Jarvis — do not just run it again.

**Run 3 — again, to prove idempotency (it should change nothing):**

```bash
ansible-playbook -i inventory.aws_ec2.yml site.yml
```

The summary at the end should show `changed=0`. If it shows changes, paste the output back to Jarvis.

If you set up a vault in Step 6, add `--ask-vault-pass` to each command above.

## After DNS is added — the certificate

Only after `jenkins-tc-2026-0053.nixlabs.in` points at the NEW instance, run:

```bash
ansible-playbook -i inventory.aws_ec2.yml site.yml -e letsencrypt_enabled=true --ask-vault-pass
```

That gets the Let's Encrypt certificate and turns on HTTPS. If you run it too early, certbot fails because it cannot prove you own the name — that is expected, not a bug. Wait for DNS, then run it again.

## What to check after

Run these on the server (log in with `ssh -i C:\Users\crazy\.ssh\id_ed25519 ec2-user@<new public DNS name>` from PowerShell, or as `deploy` once that user exists). You can also ask Jarvis to check them.

- Jenkins: open `http://jenkins-tc-2026-0053.nixlabs.in` in your browser (only works after DNS is added). First time, Jenkins shows a setup wizard. The first-time password is on the server at `/var/lib/jenkins/secrets/initialAdminPassword` — run `sudo cat /var/lib/jenkins/secrets/initialAdminPassword` to see it.
- fail2ban: `sudo fail2ban-client status sshd` — should show the jail running, 0 banned to start with.
- Healthcheck timer: `sudo systemctl status healthcheck.timer` and `sudo journalctl -u healthcheck --no-pager | tail -5` — should show `healthcheck: OK` lines every 5 minutes.
- Firewall: `sudo firewall-cmd --list-services` — should show only `dhcpv6-client http https ssh`.
- SELinux: `getenforce` — should say `Enforcing`.
- Journal checks from Part A (do these by hand — they are queries, not changes):
  ```bash
  sudo journalctl -u sshd -b --no-pager | tail -3
  sudo journalctl -p err -b --no-pager | tail -3
  sudo journalctl --since "30 minutes ago" -u sshd --no-pager | tail -3
  sudo journalctl -u sshd --no-pager | grep -i "invalid user" | tail -5
  ```
  Note: bad logins show as "Invalid user", not "failed".
- logrotate test (once, by hand — the playbook does not force a rotation):
  ```bash
  echo "test log line $(date)" | sudo tee /var/log/techcake/app.log
  sudo logrotate -f /etc/logrotate.d/techcake
  ls -l /var/log/techcake/
  ```
  You should see `app.log.1.gz` and a fresh empty `app.log`.
- SSH still works from a second window after the hardening — log in again before closing your first session, like in Part A.

## If something goes wrong

- "No hosts matched" — the Jenkins instance is not tagged `Role=jenkins`, or it is not in `ap-south-1`, or the AWS credentials in Step 3 are wrong. Check `aws ec2 describe-instances` output first.
- "Permission denied (publickey)" — Ansible is not connecting as `ec2-user`, or the key path is wrong. Check Step 4.
- A task fails halfway — paste the whole error to Jarvis. Do not edit the playbook yourself to work around it; the fix belongs in the file, so it stays repeatable.
