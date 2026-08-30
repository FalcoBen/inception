# Inception — Developer Documentation

This technical reference manual provides complete instructions for developers configuring, building, running, and maintaining the Inception infrastructure.

---

## 1. Development Environment Setup

### Directory Layout
The project repository follows a strict structural architecture:
```
.
├── Makefile
├── secrets/                  # Excluded from Git tracking
│   ├── credentials.txt
│   ├── db_password.txt
│   └── db_root_password.txt
└── srcs/
    ├── .env                  # Environment configuration
    ├── docker-compose.yml
    └── requirements/
        ├── mariadb/
        │   ├── conf/
        │   ├── Dockerfile
        │   └── tools/
        ├── nginx/
        │   ├── conf/
        │   ├── Dockerfile
        │   └── tools/
        └── wordpress/
            ├── conf/
            ├── Dockerfile
            └── tools/
```

### Environment Configuration (`srcs/.env`)
Create `srcs/.env` with required application configuration parameters:
```env
DOMAIN_NAME=<LOGIN>.42.fr

# Database Configuration Variables
MYSQL_DATABASE=wordpress
MYSQL_USER=wp_user
MYSQL_ADMIN_USER=wp_db_admin

# WordPress Setup Variables
WP_ADMIN_USER=wp_site_admin
WP_ADMIN_EMAIL=admin@example.com
WP_USER=wp_regular_user
WP_USER_EMAIL=user@example.com
```

### Secrets Management Architecture
Secret credentials must be stored inside the `secrets/` directory on the host machine:
- **`secrets/db_root_password.txt`**: Plain text MariaDB root password.
- **`secrets/db_password.txt`**: Plain text password for `MYSQL_USER`.
- **`secrets/credentials.txt`**: Plain text passwords for WordPress admin (`WP_ADMIN_USER`) and regular user (`WP_USER`).

**Why Secrets are Separated from `.env`**:
1. Environment variables (`.env`) are exposed in container metadata accessible via `docker inspect` and can easily leak into child process environments, log files, or crash dumps.
2. Docker Secrets mount files into dynamic memory (`tmpfs`) at `/run/secrets/` inside containers. The secret content never hits persistent container disk storage or process environment blocks.

---

## 2. Build & Launch Procedures

The complete build pipeline is driven by the root `Makefile` invoking `docker-compose.yml`.

### Docker Compose Architecture
- **Services**: `nginx`, `wordpress`, `mariadb`.
- **Network**: Single custom bridge network (e.g., `inception_network`).
- **Volumes**: Two named volumes bound to local host directory paths.

### Launch Commands
```bash
# Prepare directories and launch stack in detached mode
make up

# Rebuild images without cache and start stack
make re
```

---

## 3. Developer Management Commands

### Service-Specific Rebuilds
To rebuild and restart a single service after modifying its Dockerfile or configuration:
```bash
docker compose -f srcs/docker-compose.yml up -d --build --no-deps <service_name>
```
*(Replace `<service_name>` with `nginx`, `wordpress`, or `mariadb`)*

### Container Shell Access
To open an interactive shell inside a running container for debugging:
```bash
# NGINX Container
docker compose -f srcs/docker-compose.yml exec nginx sh

# WordPress Container
docker compose -f srcs/docker-compose.yml exec wordpress sh

# MariaDB Container
docker compose -f srcs/docker-compose.yml exec mariadb sh
```

### Log Streaming
Stream real-time output from all services or a specific container:
```bash
# All services
docker compose -f srcs/docker-compose.yml logs -f

# Individual service
docker compose -f srcs/docker-compose.yml logs -f mariadb
```

### Volume Data Clearing
To safely clear application and database storage:
```bash
# Stop stack and remove volumes managed by compose
docker compose -f srcs/docker-compose.yml down -v

# Manually purge files from host directories if needed
sudo rm -rf /home/<LOGIN>/data/wordpress/*
sudo rm -rf /home/<LOGIN>/data/mariadb/*
```

---

## 4. Persistent Storage Architecture & Lifecycle

### Physical Host Locations
Persistent storage utilizes Docker named volumes configured with local bind parameters:
- **WordPress Site Files Volume**:
  - Volume Name: `wordpress_data` (or equivalent named volume)
  - Host Path: `/home/<LOGIN>/data/wordpress`
  - Container Path: `/var/www/html`
- **MariaDB Database Volume**:
  - Volume Name: `mariadb_data` (or equivalent named volume)
  - Host Path: `/home/<LOGIN>/data/mariadb`
  - Container Path: `/var/lib/mysql`

### Compose Configuration Syntax
```yaml
volumes:
  wordpress_data:
    driver: local
    driver_opts:
      type: none
      o: bind
      device: /home/<LOGIN>/data/wordpress
  mariadb_data:
    driver: local
    driver_opts:
      type: none
      o: bind
      device: /home/<LOGIN>/data/mariadb
```

### Data Persistence Lifecycle
- `docker compose down`: Stops and removes service containers and isolated network bridges. **Persistent storage on disk remains completely intact.** When containers restart, site data and database states resume continuously.
- `docker compose down -v`: Stops containers and unregisters named volume declarations from Docker's internal catalog. Because the volumes are backed by local host directories (`/home/<LOGIN>/data/...`), the underlying files persist on the host filesystem unless explicitly removed via host file commands (e.g., `rm -rf`).
