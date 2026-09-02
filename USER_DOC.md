# Inception — User & Administrator Guide

Plain-language reference for anyone who needs to run, access, or troubleshoot this stack without reading Dockerfiles. For build details and developer commands, see `DEV_DOC.md`.

---

## 1. What This Stack Provides

The mandatory part is a small web infrastructure: a secure front door (NGINX), a WordPress site (PHP-FPM), and a database (MariaDB). Everything runs in isolated containers orchestrated by Docker Compose.

### Core Services (mandatory)

| Service | Role | How you reach it |
|---------|------|------------------|
| **NGINX** | HTTPS reverse proxy — the only public entrypoint to WordPress | `https://fbenalla.42.fr` (port 443) |
| **WordPress** | Content management + PHP application logic | Through NGINX only (not exposed directly) |
| **MariaDB** | Database backing the WordPress site | Internal network only (not exposed to the host) |

### Bonus Services

These run alongside the mandatory stack and expose extra ports for convenience:

| Service | Role | How you reach it |
|---------|------|------------------|
| **Static site** | Simple HTML/CSS showcase page | `http://localhost:8080` |
| **Adminer** | Web-based database browser | `http://localhost:8081` |
| **Redis** | Object cache for WordPress (via redis-cache plugin) | Internal only — no browser access |
| **FTP** | File transfer into the WordPress volume | `ftp://localhost:21` (passive ports 21100–21110) |
| **Portainer** | Docker container management UI | `https://localhost:9443` |

> **HTTPS warning**: NGINX and Portainer use self-signed certificates. Your browser will show a security warning — choose **Advanced → Proceed** to continue. This is expected in a local development setup.

---

## 2. Starting and Stopping

All commands are run from the **repository root** (where the `Makefile` lives).

### Start everything

Builds images on first run, creates data directories, and launches all containers in the background:

```bash
make
# or
make up
```

### Stop without losing data

Stops containers but keeps your WordPress files and database intact on disk:

```bash
make down
```

### Clean up Docker resources

| Command | What it does | Data safe? |
|---------|--------------|------------|
| `make clean` | Stops containers and removes unused Docker images | Yes — site files and DB remain on disk |
| `make fclean` | Full reset: wipes `/home/fbenalla/data/` and removes volumes | **No** — deletes all website and database content |

Use `make fclean` only when you want a completely fresh install.

---

## 3. Accessing the Website

### WordPress front page

Open in your browser:

```
https://fbenalla.42.fr
```

Make sure `/etc/hosts` on your machine contains:

```
127.0.0.1  fbenalla.42.fr
```

### WordPress admin dashboard

```
https://fbenalla.42.fr/wp-admin
```

Log in with the administrator account defined in `srcs/.env` (see credentials section below).

### Bonus endpoints

| What | URL | Notes |
|------|-----|-------|
| Static showcase site | `http://localhost:8080` | Plain HTTP, no login |
| Adminer (DB browser) | `http://localhost:8081` | Log in with database credentials (see below) |
| Redis cache | `https://fbenalla.42.fr/wp-admin` → **Settings → Redis** | Manage WordPress object cache (plugin UI; Redis itself runs internally) |
| Portainer | `https://localhost:9443` | Create a local admin account on first visit |
| FTP | `ftp://localhost:21` | Username: `www-data`, password in `secrets/ftp_password.txt` |

---

## 4. Credentials

Passwords are **never** stored in source code, Dockerfiles, or the `.env` file. Usernames and non-sensitive settings live in `srcs/.env`; actual passwords live in plain-text files under `secrets/` on the host.

### Where to look

| What you need | Where to find it |
|---------------|------------------|
| WordPress admin username | `srcs/.env` → `WP_ADMIN_USER` |
| WordPress admin password | `secrets/mysql_admin_password.txt` |
| WordPress regular user username | `srcs/.env` → `WP_USER` |
| WordPress regular user password | `secrets/wp_user_password.txt` |
| Database name | `srcs/.env` → `MYSQL_DATABASE` |
| Database application user | `srcs/.env` → `MYSQL_USER` |
| Database application password | `secrets/mysql_password.txt` |
| Database admin user | `srcs/.env` → `MYSQL_ADMIN_USER` |
| Database admin password | `secrets/mysql_admin_password.txt` |
| MariaDB root password | `secrets/mysql_root_password.txt` |
| FTP password | `secrets/ftp_password.txt` |

Inside running containers, these files appear at `/run/secrets/<name>` — you normally do not need to look there; edit the host-side `secrets/` files instead.

### Changing a password

1. Stop the stack: `make down`
2. Edit the relevant file in `secrets/`
3. For WordPress or database passwords, you may also need to update the password inside the running application (e.g. via `wp user update` or MariaDB `ALTER USER`) if the account was already created with the old value
4. Restart: `make up`

> Never commit anything inside `secrets/` to Git. The `.gitignore` excludes this folder by design.

---

## 5. Checking That Everything Works

### Container status

```bash
docker compose -f srcs/docker-compose.yml ps
```

All services should show **Up**. At minimum, `nginx`, `wordpress`, and `mariadb` must be running for the main site to work.

### HTTPS response

```bash
curl -kI https://fbenalla.42.fr
```

A healthy stack returns `HTTP/1.1 200` or `HTTP/2 200`.

### Service logs

If something fails during startup (common on first boot while MariaDB initializes):

```bash
# All services
docker compose -f srcs/docker-compose.yml logs -f

# One service
docker compose -f srcs/docker-compose.yml logs -f wordpress
docker compose -f srcs/docker-compose.yml logs -f mariadb
docker compose -f srcs/docker-compose.yml logs -f nginx
```

### Internal connectivity

Confirm WordPress can reach MariaDB over the Docker network:

```bash
docker compose -f srcs/docker-compose.yml exec wordpress ping -c 2 mariadb
```

### Quick visual checklist

| Check | Expected result |
|-------|-----------------|
| `https://fbenalla.42.fr` loads | WordPress front page visible |
| `https://fbenalla.42.fr/wp-admin` | WordPress login screen |
| `http://localhost:8081` | Adminer login page |
| `http://localhost:8080` | Static showcase page |
| `docker compose ps` | Core + bonus containers `Up` |

---

## 6. Where Your Data Lives

Website files and database files persist on the host even when containers are stopped:

| Content | Host path |
|---------|-----------|
| WordPress files (themes, uploads, core) | `/home/fbenalla/data/wordpress` |
| MariaDB database files | `/home/fbenalla/data/mariadb` |

These directories are created automatically by `make up`. They survive `make down` but are wiped by `make fclean`.
