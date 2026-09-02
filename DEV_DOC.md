# Inception — Developer Documentation

Technical reference for setting up, building, and maintaining this Docker Compose stack from a clean checkout. Written for developers who need to reproduce the environment, inspect a running container, or understand where data actually lives on disk.

---

## 1. Development Environment Setup

### Prerequisites

- Linux host or VM with `make`, Docker Engine, and the Docker Compose plugin (`docker compose`)
- A local DNS entry mapping your domain to the VM IP (typically `127.0.0.1 fbenalla.42.fr` in `/etc/hosts`)
- Write access to `/home/fbenalla/data/` — the Makefile creates the subdirectories on first launch

### Repository Layout

Each service owns its build context under `srcs/requirements/`. Mandatory services sit at the top level; bonus services are grouped under `bonus/` so the mandatory stack stays easy to read during evaluation.

```
.
├── Makefile
├── README.md
├── USER_DOC.md
├── DEV_DOC.md
├── secrets/                              # Git-ignored; one file per credential
│   ├── mysql_root_password.txt           # → /run/secrets/db_root_password
│   ├── mysql_password.txt                # → /run/secrets/db_password
│   ├── mysql_admin_password.txt          # → /run/secrets/db_admin_password
│   ├── wp_user_password.txt              # → /run/secrets/wp_user_password
│   └── ftp_password.txt                  # → /run/secrets/ftp_password
└── srcs/
    ├── .env                              # Non-sensitive runtime configuration
    ├── docker-compose.yml
    └── requirements/
        ├── mariadb/
        │   ├── conf/50-server.cnf
        │   ├── Dockerfile
        │   ├── .dockerignore
        │   └── tools/mariadb-script.sh   # DB init + secret loading
        ├── nginx/
        │   ├── conf/nginx.conf           # TLS + FastCGI to wordpress:9000
        │   ├── Dockerfile
        │   └── .dockerignore
        ├── wordpress/
        │   ├── conf/www.conf             # PHP-FPM pool config
        │   ├── Dockerfile
        │   ├── .dockerignore
        │   └── tools/wordpress-script.sh # wp-cli install + user setup
        └── bonus/
            ├── adminer/Dockerfile
            ├── ftp/
            │   ├── conf/vsftpd.conf
            │   ├── Dockerfile
            │   └── tools/ftp-script.sh
            ├── portainer/Dockerfile
            ├── redis/Dockerfile
            └── static/
                ├── Dockerfile
                └── site/                 # Plain HTML/CSS showcase page
```

All images are built `FROM debian:bookworm` — no pre-built application images are pulled from Docker Hub.

### Environment Configuration (`srcs/.env`)

Create `srcs/.env` before the first build. Values here are intentionally non-sensitive; passwords never belong in this file.

```env
DOMAIN_NAME=fbenalla.42.fr

MYSQL_DATABASE=wordpress
MYSQL_USER=wp_user
MYSQL_ADMIN_USER=fbenalla_sql

WP_ADMIN_USER=fbenalla_root
WP_ADMIN_EMAIL=fbenalla@student.1337.ma
WP_USER=fbenalla_user
WP_USER_EMAIL=user@student.1337.ma

FTP_USER=ftpuser
```

### Secrets Management

Host-side files under `secrets/` are mapped in `docker-compose.yml` to in-container paths at `/run/secrets/<name>`. Entrypoint scripts read them with `cat` — they are never exported as environment variables.

| Host file | Compose secret name | Mounted in | Purpose |
|-----------|---------------------|------------|---------|
| `mysql_root_password.txt` | `db_root_password` | mariadb, wordpress | MariaDB root account |
| `mysql_password.txt` | `db_password` | mariadb, wordpress | `MYSQL_USER` database password |
| `mysql_admin_password.txt` | `db_admin_password` | mariadb, wordpress | `MYSQL_ADMIN_USER` password |
| `wp_user_password.txt` | `wp_user_password` | wordpress | `WP_USER` login password |
| `ftp_password.txt` | `ftp_password` | ftp | FTP account password |

**Why keep secrets out of `.env`**: Docker Compose injects `.env` values into the container environment, where they are visible through `docker inspect` and `docker exec <container> env`. Secret files mounted at `/run/secrets/` stay outside that environment block.

---

## 2. Build & Launch

The root `Makefile` is the only entry point you need. It prepares host directories, then delegates to Compose.

| Target | What it does |
|--------|--------------|
| `make` / `make up` | Creates `/home/<fbenalla>/data/{wordpress,mariadb}`, builds images, starts stack detached |
| `make down` | Stops and removes containers and the `inception` network |
| `make clean` | `down` + `docker system prune -a --force` (removes unused images) |
| `make fclean` | `clean` + wipes host data dirs + removes named volumes |
| `make re` | Full reset then rebuild from scratch |

### Service Map

| Service | Image tag | Published ports | Persistent volume |
|---------|-----------|-----------------|-------------------|
| nginx | `nginx:v1` | `443` | `wordpress_data` (read site files) |
| wordpress | `wordpress:v1` | — (internal `9000`) | `wordpress_data` |
| mariadb | `mariadb:v1` | — (internal `3306`) | `mariadb_data` |
| static | `static:v1` | `8080` | — |
| adminer | `adminer:v1` | `8081` | — |
| redis | `redis:v1` | — (internal `6379`) | — |
| ftp | `ftp:v1` | `21`, `21100-21110` | `wordpress_data` (shared with WP) |
| portainer | `portainer:v1` | `9443` | `portainer_data` |

All services attach to the custom bridge network `inception`. Only NGINX publishes port 443 for the mandatory HTTPS entrypoint; bonus services may expose additional ports as listed above.

### First Launch

```bash
# From repository root
make up
```

On success, verify the stack:

```bash
docker compose -f srcs/docker-compose.yml ps
```

---

## 3. Day-to-Day Developer Commands

### Rebuild a Single Service

After editing a Dockerfile, config file, or entrypoint script:

```bash
docker compose -f srcs/docker-compose.yml up -d --build --no-deps <service>
```

Replace `<service>` with any compose service name (`nginx`, `wordpress`, `mariadb`, `redis`, `ftp`, etc.).

### Shell Access

```bash
docker compose -f srcs/docker-compose.yml exec nginx sh
docker compose -f srcs/docker-compose.yml exec wordpress sh
docker compose -f srcs/docker-compose.yml exec mariadb sh
```

MariaDB also exposes the client directly:

```bash
docker compose -f srcs/docker-compose.yml exec mariadb mariadb -u root -p
# password is read from /run/secrets/db_root_password inside the container
```

### Logs

```bash
# Entire stack
docker compose -f srcs/docker-compose.yml logs -f

# One service — useful after a failed entrypoint script
docker compose -f srcs/docker-compose.yml logs -f wordpress
```

### Quick Health Checks

```bash
# TLS endpoint (mandatory)
curl -kI https://fbenalla.42.fr

# Bonus endpoints
curl -I http://localhost:8080          # static site
curl -kI https://localhost:9443        # portainer
```

---

## 4. Persistent Storage

### Where Data Lives

Docker named volumes back onto fixed host paths via `driver_opts`. This satisfies the subject rule (named volumes, not inline bind mounts) while keeping files under `/home/fbenalla/data/`.

| Volume | Host path | Container mount | Contents |
|--------|-----------|-----------------|----------|
| `mariadb_data` | `/home/fbenalla/data/mariadb` | `/var/lib/mysql` | MariaDB data files |
| `wordpress_data` | `/home/fbenalla/data/wordpress` | `/var/www/html` | WordPress core, uploads, themes |
| `portainer_data` | Docker-managed default path | `/data` | Portainer state (bonus) |

### Compose Volume Declaration

```yaml
volumes:
  mariadb_data:
    driver: local
    driver_opts:
      type: none
      o: bind
      device: /home/fbenalla/data/mariadb
  wordpress_data:
    driver: local
    driver_opts:
      type: none
      o: bind
      device: /home/fbenalla/data/wordpress
```

These entries are **named volumes** — they appear in `docker volume ls` and are managed by Docker's volume driver. The `driver_opts` only tell Docker which host directory to use as backing storage; they are not the forbidden pattern of writing a raw host path directly in a service's `volumes:` list.

### Lifecycle Notes

- `make down` — containers and the `inception` network are removed; data on disk is untouched.
- `make fclean` — additionally empties `/home/fbenalla/data/wordpress/*` and `/home/fbenalla/data/mariadb/*`, then removes named volume registrations.
- `docker compose down -v` — unregisters volumes from Docker's catalog. Because backing data lives on the host filesystem, files remain until you delete them manually:

```bash
sudo rm -rf /home/fbenalla/data/wordpress/*
sudo rm -rf /home/fbenalla/data/mariadb/*
```

---

## 5. Common Pitfalls

| Symptom | Likely cause | Fix |
|---------|--------------|-----|
| `502 Bad Gateway` on HTTPS | PHP-FPM not ready or wrong FastCGI upstream | Check `docker compose logs wordpress`; confirm `wordpress:9000` in `nginx.conf` |
| WordPress install loop | MariaDB not accepting connections yet | Entrypoint waits on DB; inspect `mariadb-script.sh` logs |
| Empty `/home/fbenalla/data/` after `make up` | `prepare` target not run | Always launch via `make`/`make up`, not raw `docker compose` |
| Secret not found at runtime | Missing file in `secrets/` or wrong filename | Match host filenames exactly to the `secrets:` block in compose |
| Site unreachable by domain | `/etc/hosts` missing entry | Add `127.0.0.1 fbenalla.42.fr` |
