# Ansible Web Tools Installer

Automated Ansible-based installer for a complete self-hosted web toolset. Deploy a private cloud, development infrastructure, or both — all containerized via Docker and served over HTTPS — with a single command.

---

## Table of Contents

- [Overview](#overview)
- [Features](#features)
- [Requirements](#requirements)
  - [Hardware](#hardware)
  - [Software](#software)
  - [Network](#network)
  - [DNS](#dns)
- [Quick Start](#quick-start)
- [Configuration](#configuration)
  - [global_vars.yml](#global_varsyml)
  - [Per-role variables](#per-role-variables)
- [HTTPS Certificates](#https-certificates)
  - [Auto-generated (Let's Encrypt)](#auto-generated-lets-encrypt)
  - [Manual certificates](#manual-certificates)
- [Hosts](#hosts)
- [Playbooks and Scripts](#playbooks-and-scripts)
- [Roles](#roles)
- [Updating](#updating)
- [Backup and restore](#backup-and-restore)
- [Firewall](#firewall)
- [Upgrading from a previous version of this project](#upgrading-from-a-previous-version-of-this-project)
- [Post-Installation Access](#post-installation-access)
- [Troubleshooting](#troubleshooting)
- [Development and tests](#development-and-tests)
- [Contributing](#contributing)

---

## Overview

This project installs and configures a curated set of self-hosted web tools on a remote server using Ansible. All services run in Docker containers behind an Nginx reverse proxy with automatic HTTPS via Let's Encrypt (or your own certificates).

Three installer modes are available:

| Installer | Command | What it installs |
|-----------|---------|-----------------|
| Cloud tools | `./install_cloud.sh` | Nextcloud, OnlyOffice, Collabora, e-mail server, OpenLDAP |
| Dev tools | `./install_devtools.sh` | GitLab, Jenkins, Nexus, SonarQube |
| All tools | `./install_all.sh` | Everything above |

---

## Features

### Cloud suite
- **Private cloud storage** via [Nextcloud](https://nextcloud.com/) — file sync, sharing, and Nextcloud Talk for integrated instant messaging and video calls.
- **Online document editing** with MS Office compatibility via [OnlyOffice](https://www.onlyoffice.com/) and LibreOffice compatibility via [Collabora](https://www.collaboraoffice.com/).
- **E-mail server** with SPAM filtering via [Poste.io](https://poste.io/).
- **LDAP directory** for centralized user management via [OpenLDAP](https://github.com/osixia/docker-openldap).

### Development suite
- **Git repositories** via [GitLab](https://gitlab.com/).
- **CI/CD pipelines** via [Jenkins](https://www.jenkins.io/).
- **Artifact repository** via [Nexus Repository](https://www.sonatype.com/products/nexus-repository).
- **Code quality analysis** via [SonarQube](https://www.sonarqube.org/).

### Infrastructure
- **Reverse proxy** via [Nginx](https://www.nginx.com/) — single entry point for all services.
- **Automatic HTTPS** via [Let's Encrypt](https://letsencrypt.org/) with auto-renewal, or bring your own certificates.
- **Fully unattended deployment** via [Ansible](https://www.ansible.com/).
- **Docker-based services** pinned to explicit versions, with a safe update playbook (backup first) and a backup script.

---

## Requirements

### Hardware

| Profile | RAM | CPU cores | Free disk |
|---------|-----|-----------|-----------|
| Cloud tools only | 4 GB min / 8 GB rec. | 2 min / 4 rec. | 10 GB min |
| Dev tools only | 8 GB min / 16 GB rec. | 4 min / 6 rec. | 15 GB min |
| All tools | 16 GB min | 6 min | 25 GB min |

> **Note:** The more disk space available, the better — cloud storage, e-mail data, artifacts, and VCS repositories all grow over time.

### Software

**On the target server:**
- Debian 11+ or Ubuntu Server 22.04+ LTS (Docker Engine, the Compose v2 plugin and Python 3 are installed by the installer)
- SSH server running
- `root` user or a user with `sudo` permissions

**On your local machine (where you run the installer):**
- [Ansible](https://docs.ansible.com/ansible/latest/installation_guide/intro_installation.html) (ansible-core 2.16+)
- The Ansible collections used by the roles (`community.docker` 3.6+, `community.general`, `community.crypto`, `ansible.posix`):
  ```bash
  ansible-galaxy collection install -r requirements.yml
  ```

### Network

The target server needs outbound internet access. For external access, the following ports must be reachable (open/forwarded if behind NAT):

| Port | Protocol | Service |
|------|----------|---------|
| 80 | HTTP | Nginx (redirect to HTTPS / Let's Encrypt challenge) |
| 443 | HTTPS | Nginx (all web services) |
| 25 | SMTP | E-mail |
| 110 | POP3 | E-mail |
| 143 | IMAP | E-mail |
| 465 | SMTPS | E-mail |
| 587 | SMTP submission | E-mail |
| 993 | IMAPS | E-mail |
| 995 | POP3S | E-mail |
| 636 | LDAPS | OpenLDAP |
| 8022 | SSH | GitLab Git over SSH (`gitlab_ssh_port`) |
| 50000 | TCP | Jenkins inbound agents (only if `jenkins_agent_port_published: true`) |

### DNS

All subdomain names are configurable via Ansible variables. The defaults below assume `yourdomain.com` as the root domain.

- `yourdomain.com` → A record pointing to your server's public IP
- `cloud.yourdomain.com` → CNAME to root domain *(Nextcloud)*
- `mail.yourdomain.com` → CNAME to root domain *(e-mail server)*
- `ldap.yourdomain.com` → CNAME to root domain *(OpenLDAP)*
- `collabora.yourdomain.com` → CNAME to root domain *(Collabora)*
- `onlyoffice.yourdomain.com` → CNAME to root domain *(OnlyOffice)*
- `gitlab.yourdomain.com` → CNAME to root domain *(GitLab)*
- `jenkins.yourdomain.com` → CNAME to root domain *(Jenkins)*
- `nexus.yourdomain.com` → CNAME to root domain *(Nexus)*
- `sonar.yourdomain.com` → CNAME to root domain *(SonarQube)*
- MX record: `mail.yourdomain.com` with priority 10

---

## Quick Start

0. **Install the Ansible collections**: `ansible-galaxy collection install -r requirements.yml`.
1. **Configure DNS** as described [above](#dns).
2. **Forward ports** if the server is behind NAT — see [Network](#network).
3. **Edit `hosts.cfg`** with your server's IP and credentials — see [Hosts](#hosts).
4. **Edit `global_vars.yml`**: set at least `root_domain` and `email_certbot`.
5. **Set service passwords** in the per-role `defaults/main.yml` files (or override them in `global_vars.yml`) — see [Per-role variables](#per-role-variables).
6. **Run the installer**:
   ```bash
   ./install_cloud.sh      # cloud tools only
   ./install_devtools.sh   # dev tools only
   ./install_all.sh        # everything
   ```

---

## Configuration

### global_vars.yml

The main configuration file. Located at the project root.

| Variable | Description | Required | Default |
|----------|-------------|----------|---------|
| `public_server` | Use Let's Encrypt for HTTPS and validate DNS. Set to `False` to use [manual certificates](#manual-certificates). | No | `True` |
| `webtools_manage_containers` | Start/restart the containers. `False` only renders the configuration files (review or test without Docker). | No | `True` |
| `firewall_enabled` | Install and configure UFW on the host. See [Firewall](#firewall). | No | `False` |
| `backup_cron_enabled` | Schedule the daily backup. See [Backup and restore](#backup-and-restore). | No | `False` |
| `install_proxy_base` | Install the Nginx proxy base. **Must be `True` on first installation.** | No | `True` |
| `install_root` | Create the root domain HTTPS cert and Nginx vhost. | No | `True` |
| `install_nextcloud` | Install Nextcloud. | No | `True` |
| `install_email` | Install e-mail server. | No | `True` |
| `install_ldap` | Install OpenLDAP. | No | `True` |
| `install_collabora` | Install Collabora. | No | `True` |
| `install_onlyoffice` | Install OnlyOffice. | No | `True` |
| `install_gitlab` | Install GitLab. | No | `True` |
| `install_jenkins` | Install Jenkins. | No | `True` |
| `install_nexus` | Install Nexus. | No | `True` |
| `install_sonar` | Install SonarQube. | No | `True` |
| `root_domain` | Your root domain (also used as the e-mail and LDAP domain). | **Yes** | `mydomain.com` |
| `cloud_domain` | Nextcloud subdomain. | No | `cloud.{{root_domain}}` |
| `mail_domain` | E-mail server subdomain. | No | `mail.{{root_domain}}` |
| `ldap_domain` | OpenLDAP subdomain. | No | `ldap.{{root_domain}}` |
| `collabora_domain` | Collabora subdomain. | No | `collabora.{{root_domain}}` |
| `onlyoffice_domain` | OnlyOffice subdomain. | No | `onlyoffice.{{root_domain}}` |
| `gitlab_domain` | GitLab subdomain. | No | `gitlab.{{root_domain}}` |
| `jenkins_domain` | Jenkins subdomain. | No | `jenkins.{{root_domain}}` |
| `nexus_domain` | Nexus subdomain. | No | `nexus.{{root_domain}}` |
| `sonar_domain` | SonarQube subdomain. | No | `sonar.{{root_domain}}` |
| `email_certbot` | E-mail address for Let's Encrypt notifications. | **Yes** (if `public_server: True`) | `admin@mydomain.com` |
| `root_directory_deploy` | Base installation directory on the server. | No | `/opt` |
| `directory_deploy_cloud` | Installation directory for cloud services. | No | `{{root_directory_deploy}}/cloud` |
| `directory_volumes_cloud` | Docker volumes directory for cloud services. | No | `{{directory_deploy_cloud}}/dockervolumes` |
| `directory_scripts_cloud` | Scripts directory for cloud services. | No | `{{directory_deploy_cloud}}/dockerscripts` |
| `directory_deploy_devtools` | Installation directory for dev tools. | No | `{{root_directory_deploy}}/devtools` |
| `directory_volumes_devtools` | Docker volumes directory for dev tools. | No | `{{directory_deploy_devtools}}/dockervolumes` |
| `directory_scripts_devtools` | Scripts directory for dev tools. | No | `{{directory_deploy_devtools}}/dockerscripts` |
| `directory_deploy_proxy` | Installation directory for the proxy. | No | `{{root_directory_deploy}}/proxy` |

### Per-role variables

Every role has a `defaults/main.yml`. Any variable can be overridden in `global_vars.yml` or with `-e`.

**Passwords and secrets** — they **must** be changed before installation:

| File | Variable | Default |
|------|----------|---------|
| `roles/openldap/defaults/main.yml` | `initial_openldap_admin_password` | `changemenow` |
| `roles/nextcloud/defaults/main.yml` | `initial_nextcloud_admin_password` | `changemenow` |
| `roles/collabora/defaults/main.yml` | `secret_collabora` | `longsecretfornoonefigureout` |
| `roles/onlyoffice/defaults/main.yml` | `secret_onlyoffice` | `longsecretfornoonefigureout` |

The database passwords of Nextcloud (MariaDB) and SonarQube (PostgreSQL) are still fixed in their `docker-compose.yml.j2` templates.

**Image versions** — all images are pinned (no `latest`). To update a service, change its variable and run [`update.sh`](#updating):

| Variable | Default | Notes |
|----------|---------|-------|
| `nextcloud_image` | `nextcloud:35-apache` | Nextcloud cannot skip major versions: bump one major at a time. |
| `nextcloud_mariadb_image` | `mariadb:11.8` | Nextcloud supports MariaDB 10.11, 11.4, 11.8, 12.3 and 13.2. |
| `nextcloud_redis_image` | `redis:8.6-alpine` | |
| `onlyoffice_image` | `onlyoffice/documentserver:9.3.0.1` | |
| `collabora_image` | `collabora/code:26.04.7.1.1` | |
| `email_image` | `analogic/poste.io:2.5.29` | |
| `openldap_image`, `openldap_admin_image` | `osixia/openldap:1.5.0`, `osixia/phpldapadmin:0.9.0` | |
| `gitlab_image` | `gitlab/gitlab-ce:19.7.0-ce.0` | GitLab has required upgrade stops: do not skip versions. |
| `jenkins_base_image` | `jenkins/jenkins:2.580.3-lts-jdk21` | A local image with Ansible is built on top of it. |
| `nexus_image` | `sonatype/nexus3:3.99.2` | |
| `sonar_image`, `sonar_postgres_image` | `sonarqube:26.12.0.136340-community`, `postgres:17` | A PostgreSQL major version cannot be changed in place. |
| `proxy_nginx_image`, `proxy_certbot_image` | `nginx:1.31-alpine`, `certbot/certbot:v5.12.1` | |

> **Existing servers:** these defaults suit a new installation. If the server already runs other versions, set the variables to what is running (`docker ps`) *before* the first run, and plan upgrades on purpose. In particular `mariadb:10.3` (the previous default) is no longer supported by Nextcloud, and moving to a supported MariaDB needs a dump/restore or the MariaDB upgrade path.

**Other variables**

| Variable | Default | Description |
|----------|---------|-------------|
| `gitlab_ssh_port` | `8022` | Host port for Git over SSH. |
| `gitlab_shm_size` | `256m` | `/dev/shm` size of the GitLab container (required by Prometheus). |
| `gitlab_trusted_proxies`, `nextcloud_trusted_proxies` | `[127.0.0.1]` | Extra trusted proxies. The subnet of `proxy_network` (where Nginx connects from) is always added. |
| `jenkins_agent_port_published` | `true` | Publish port 50000 for inbound agents. |
| `sonar_vm_max_map_count`, `sonar_fs_file_max`, `sonar_nofile`, `sonar_nproc` | `524288`, `131072`, `131072`, `8192` | Host limits required by SonarQube (applied with `sysctl` and `limits.d`). |
| `checkdomains_dns_server` | `8.8.8.8` | DNS server used to check the domains. |

---

## HTTPS Certificates

All services are served exclusively over HTTPS.

### Auto-generated (Let's Encrypt)

Set `public_server: True` in `global_vars.yml` and provide a valid `email_certbot`. The installer will:
- Obtain a certificate for each enabled service subdomain.
- Configure auto-renewal automatically.

### Manual certificates

Set `public_server: False` in `global_vars.yml` and place your certificates in the corresponding directories **before** running the installer. Certificates must be named exactly:

| File | Content |
|------|---------|
| `cert.pem` | Public certificate |
| `privkey.pem` | Private key |
| `chain.pem` | CA chain / intermediate certificate |

Certificate directories:

| Directory | Service |
|-----------|---------|
| `roles/proxy/files/root_certs/` | Root domain (`yourdomain.com`) — only needed if `install_root: True` |
| `roles/proxyvhosts/files/cloud_certs/` | Nextcloud (`cloud.yourdomain.com`) |
| `roles/proxyvhosts/files/collabora_certs/` | Collabora (`collabora.yourdomain.com`) |
| `roles/proxyvhosts/files/onlyoffice_certs/` | OnlyOffice (`onlyoffice.yourdomain.com`) |
| `roles/proxyvhosts/files/mail_certs/` | E-mail server (`mail.yourdomain.com`) |
| `roles/proxyvhosts/files/ldap_certs/` | OpenLDAP (`ldap.yourdomain.com`) |
| `roles/proxyvhosts/files/gitlab_certs/` | GitLab (`gitlab.yourdomain.com`) |
| `roles/proxyvhosts/files/jenkins_certs/` | Jenkins (`jenkins.yourdomain.com`) |
| `roles/proxyvhosts/files/nexus_certs/` | Nexus (`nexus.yourdomain.com`) |
| `roles/proxyvhosts/files/sonar_certs/` | SonarQube (`sonar.yourdomain.com`) |

---

## Hosts

Edit `hosts.cfg` to point the installer at your target server. The file uses standard [Ansible inventory](https://docs.ansible.com/ansible/latest/inventory_guide/intro_inventory.html) syntax:

```ini
[default]
10.0.0.12  ansible_ssh_user=myuser  ansible_ssh_pass=mypassword  ansible_become_pass=mypassword
```

- If the user is `root`, `ansible_become_pass` is not required.
- If the user is non-root, it must have `sudo` privileges and `ansible_become_pass` must be set.
- SSH key authentication is supported (recommended) — omit `ansible_ssh_pass` and use `ansible_ssh_private_key_file`, for example:
  ```ini
  10.0.0.12  ansible_user=myuser  ansible_ssh_private_key_file=~/.ssh/id_ed25519
  ```

---

## Playbooks and Scripts

Each script is a thin wrapper around `ansible-playbook`. Extra arguments are passed through (`./install_all.sh --check`, `-e key=value`, `--tags`...).

| Script | Playbook | What it does |
|--------|----------|--------------|
| `install_cloud.sh` | `install_cloud.yml` | Installs the cloud services (Nextcloud, OnlyOffice, Collabora, e-mail, OpenLDAP) |
| `install_devtools.sh` | `install_devtools.yml` | Installs the dev tools (GitLab, Jenkins, Nexus, SonarQube) |
| `install_all.sh` | `install_all.yml` | Installs everything |
| `update.sh` | `update.yml` | Backs up, then applies the configured image versions — see [Updating](#updating) |
| `backup.sh` | `backup.yml` | Runs a backup now — see [Backup and restore](#backup-and-restore) |

Playbooks are standard [Ansible playbooks](https://docs.ansible.com/ansible/latest/playbook_guide/playbooks_intro.html) composed of [roles](https://docs.ansible.com/ansible/latest/playbook_guide/playbooks_reuse_roles.html). The list of services (domain, group, certificate directory) lives in `group_vars/all/services.yml`; the DNS check, the certificates and the backup are generated from it.

---

## Roles

| Role | Description |
|------|-------------|
| `firewall` | Optional UFW firewall (`firewall_enabled: True`). |
| `checkdocker` | Installs Docker Engine, the Compose v2 plugin and the Python Docker SDK. |
| `checkdomains` | Checks that every enabled domain (and the MX record) points to the public IP of the server. Only when `public_server: True`. |
| `proxy` | Nginx reverse proxy base (if `install_proxy_base: True`) and root HTTPS vhost (if `install_root: True`). |
| `proxyvhosts` | HTTPS certificates (Let's Encrypt or manual) for every enabled service. |
| `openldap`, `email`, `collabora`, `onlyoffice`, `nextcloud` | Cloud services (each enabled with its `install_*` variable). |
| `gitlab`, `jenkins`, `nexus`, `sonar` | Dev tools (each enabled with its `install_*` variable). |
| `showadminpasswords` | Shows the initial admin passwords of Jenkins and Nexus. |
| `backup` | Installs the backup script and (optionally) its cron job. |
| `webtools_common` | Task files shared by the service roles (compose deployment, certificates, waits). Not applied directly. |

---

## Updating

1. Change the image variable(s) in `global_vars.yml` (see [Per-role variables](#per-role-variables)) — respect each product's upgrade path.
2. Run `./update.sh`. It takes a [backup](#backup-and-restore) first (skip it with `-e update_skip_backup=true`), regenerates the configuration, pulls the new images, recreates the containers and waits until they are healthy.

Do not use `docker compose down -v` or remove images by hand: the playbook handles it.

---

## Backup and restore

`backup.sh` (or `backup_cron_enabled: True` for a daily run at 03:30) writes to `/opt/backups/<date>/`, keeps 7 days (`backup_retention_days`) and can copy to another host with `backup_rsync_target`.

| Service | What is saved |
|---------|---------------|
| All | `proxy-certs.tar.gz` (certificates) |
| Nextcloud | database dump + `nextcloud-files.tar.gz` (config, data, apps), in maintenance mode while it runs |
| GitLab | native `gitlab-backup` + `gitlab-config.tar.gz` (contains `gitlab-secrets.json`) |
| SonarQube | PostgreSQL dump + extensions |
| OpenLDAP | LDIF of config and data |
| Jenkins, Nexus, e-mail | archive of the data directory |

Set `backup_stop_containers: True` to stop Jenkins, Nexus and the mail server while their data is archived (consistent copy, short downtime). Otherwise those archives are taken while running. For Nexus, also schedule its built-in database export task.

**Restore** (manual, with the service stopped; adapt paths to `/opt/...`):

```bash
# Nextcloud: restore files, then the database
tar -xzf nextcloud-files.tar.gz -C /opt/cloud/dockervolumes/nextcloud
gunzip -c nextcloud-db.sql.gz | docker exec -i nextcloud-mariadb sh -c 'mariadb -uroot -p"$MYSQL_ROOT_PASSWORD" nextcloud'
# GitLab: put gitlab-config.tar.gz back, copy the .tar into the backups dir, then
docker exec -it gitlab gitlab-backup restore BACKUP=<timestamp>
# SonarQube
gunzip -c sonar-db.sql.gz | docker exec -i postgres_sonar psql -U sonar sonar
# Jenkins / Nexus / e-mail
tar -xzf jenkins.tar.gz -C /opt/devtools/dockervolumes
```

Test a restore on another server before you need it.

---

## Firewall

`firewall_enabled: True` installs UFW, allows SSH (`ansible_port`, default 22), 80, 443 and the ports of the enabled services, and denies the rest of the incoming traffic.

> **Docker limitation:** Docker publishes container ports with its own iptables rules, which UFW does not filter. The firewall protects the host itself; to close a published port (for example Jenkins agents) set `jenkins_agent_port_published: False` or use a network firewall in front of the server.

---

## Upgrading from a previous version of this project

- **Collections and Docker Compose v2:** run `ansible-galaxy collection install -r requirements.yml`. The playbooks install the Compose v2 plugin; the old `docker-compose` binary is left in place but no longer used.
- **Renamed roles:** `checkdomainscloud`/`checkdomainsdevtools` → `checkdomains`; `proxycloud`/`proxydevtools` → `proxyvhosts`. **Manual certificates** must be moved to `roles/proxyvhosts/files/<service>_certs/`.
- **Role variables moved** from `vars/main.yml` to `defaults/main.yml` (same names).
- **Image versions:** see the warning in [Per-role variables](#per-role-variables).
- **Nexus:** the compose service was wrongly named `jenkins`. It is now `nexus` and the old container is removed as an orphan on the next run.
- **Nextcloud:** the proxy settings are applied with `occ` instead of editing `config.php`; Redis now uses the official image (cache only, nothing to migrate).
- **GitLab:** the `nginx[...]` keys became `gitlab_rails['nginx'][...]`, and the wrong `X-Forwarded-Proto => "http"` header override was removed.
- **Update scripts:** the per-service `update*.sh` scripts were replaced by `update.yml`.
- **Directories:** volumes are no longer created with mode `0777`, and `recurse` no longer re-applies permissions to existing data on each run.

---

## Post-Installation Access

After a successful run, services are available at the following URLs (using default subdomain values):

| Service | URL | Default credentials |
|---------|-----|---------------------|
| Nextcloud | `https://cloud.yourdomain.com` | `admin` / value of `initial_nextcloud_admin_password` |
| E-mail (Poste.io) | `https://mail.yourdomain.com` | Set up on first login |
| OpenLDAP web UI | `https://ldap.yourdomain.com` | `cn=admin,dc=yourdomain,dc=com` / value of `initial_openldap_admin_password` |
| GitLab | `https://gitlab.yourdomain.com` | Set up on first login |
| Jenkins | `https://jenkins.yourdomain.com` | Shown by `showadminpasswords` role |
| Nexus | `https://nexus.yourdomain.com` | Shown by `showadminpasswords` role |
| SonarQube | `https://sonar.yourdomain.com` | `admin` / `admin` *(change immediately)* |
| Collabora | `https://collabora.yourdomain.com` | Configured from within Nextcloud |
| OnlyOffice | `https://onlyoffice.yourdomain.com` | Configured from within Nextcloud |
| OpenLDAP (LDAPS) | `ldaps://ldap.yourdomain.com:636` | — |

> **Note:** Collabora and OnlyOffice do not expose a user-facing UI at their URLs — they are backend document editing services that integrate with Nextcloud.

---

## Troubleshooting

**SSH connection refused on first run**

Ansible requires an accepted SSH host key. Connect manually before running the installer:
```bash
ssh root@your-server-ip
```
Accept the fingerprint, then re-run the installer.

**Let's Encrypt certificate generation fails**

- Ensure all DNS records are fully propagated before running.
- Verify the required ports (80 and 443) are reachable from the internet.
- Check that the `email_certbot` variable is set to a valid e-mail address.

**Domain validation fails (`checkdomains`)**

The installer checks that each subdomain resolves to the server's public IP and lists every domain that does not. The playbook aborts before changing anything. Confirm DNS propagation with:
```bash
dig cloud.yourdomain.com
```

**Services not accessible after installation**

Check that the Nginx proxy container is running on the server:
```bash
docker ps | grep nginx
```

---

## Development and tests

```bash
pip install -r requirements-dev.txt
ansible-galaxy collection install -r requirements.yml
make lint     # yamllint + ansible-lint (production profile)
make syntax   # --syntax-check of every playbook
make test     # Molecule: renders every role in a Debian container (needs Docker)
```

The Molecule scenario (`molecule/default`) runs `install_all.yml` with `webtools_manage_containers: False`, so no service container is started: it checks that the playbooks converge, that a second run changes nothing, and that the generated compose files, Nginx virtual hosts, certificates and backup script are correct. It does **not** start the real services or request Let's Encrypt certificates. The same checks run in GitHub Actions (`.github/workflows/ci.yml`).

---

## Contributing

Pull requests are welcome. For significant changes, please open an issue first to discuss what you would like to change.

---
