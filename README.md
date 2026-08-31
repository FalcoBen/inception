# Inception

*This project has been created as part of the 42 curriculum by <fbenalla>.*

---

## Description

**Inception** is a System Administration project designed to build a complete, isolated, and secure web infrastructure using **Docker Compose** on a dedicated Virtual Machine. 

The primary objective is to containerize a web application stack composed of three core services running inside dedicated containers:
1. **NGINX**: Acts as the sole entrypoint to the infrastructure, serving traffic exclusively over HTTPS via TLSv1.2 or TLSv1.3.
2. **WordPress + PHP-FPM**: Handles application logic and dynamic content rendering without NGINX installed inside its container.
3. **MariaDB**: Provides relational database storage for WordPress without NGINX installed inside its container.

The services communicate over a custom isolated Docker bridge network. Credentials and sensitive information are securely managed using **Docker Secrets** mapped from external secret files to `/run/secrets/`, preventing sensitive data exposure in standard environment variables or container images. Persistent data for WordPress website files and MariaDB database files are stored in two dedicated **Docker named volumes** backed by explicit host bind paths under `/home/<LOGIN>/data`.

---

## Instructions

### Prerequisites
- Operating System: Linux environment (running within a Virtual Machine as required by project guidelines).
- Tools Installed: `make`, `docker`, `docker-compose` (or `docker compose` plugin).
- Local Domain Configuration: Add the custom domain pointing to your local IP in `/etc/hosts`:
  ```bash
  127.0.0.1 <DOMAIN_NAME>
  ```
  *(Replace `<DOMAIN_NAME>` with `<LOGIN>.42.fr`)*

### Environment & Secrets Setup
Before starting the infrastructure, ensure the environment file and secrets folder are created at the expected locations:

1. **Environment File (`srcs/.env`)**:
   Create `srcs/.env` with non-sensitive configurations:
   ```env
   DOMAIN_NAME=<LOGIN>.42.fr
   MYSQL_DATABASE=wordpress
   MYSQL_USER=wp_user
   MYSQL_ADMIN_USER=wp_db_admin
   WP_ADMIN_USER=wp_site_admin
   WP_ADMIN_EMAIL=admin@example.com
   WP_USER=wp_regular_user
   WP_USER_EMAIL=user@example.com
   ```

2. **Secrets Directory (`secrets/`)**:
   Create a root-level `secrets/` folder containing plain text secret files (strictly ignored by `.gitignore`):
   ```
   secrets/
   ├── db_root_password.txt
   ├── db_password.txt
   └── credentials.txt
   ```
   - `db_root_password.txt`: Contains the MariaDB root password.
   - `db_password.txt`: Contains the database password for `MYSQL_USER`.
   - `credentials.txt`: Contains passwords for WordPress admin and standard users.

### Building and Running
All management commands are executed via the root `Makefile`:

- **Build and Start Containers**:
  ```bash
  make
  # or
  make up
  ```
  This target automatically creates host storage directories (`/home/<LOGIN>/data/wordpress` and `/home/<LOGIN>/data/mariadb`), builds custom Docker images without pulling pre-built application images, and launches the stack detached.

- **Stop Containers**:
  ```bash
  make down
  ```

- **Clean Resources** (Stops containers and removes Docker networks/images):
  ```bash
  make clean
  ```

- **Full Reset** (Cleans containers, networks, images, and purges persistent host volumes):
  ```bash
  make fclean
  ```

- **Rebuild**:
  ```bash
  make re
  ```

---

## Resources

### Official Documentation & References
- [Docker Documentation](https://docs.docker.com/)
- [Docker Compose Specification](https://docs.docker.com/compose/)
- [NGINX Administration Guide](https://nginx.org/en/docs/)
- [MariaDB Knowledge Base](https://mariadb.com/kb/en/)
- [WordPress CLI Documentation](https://developer.wordpress.org/cli/commands/)
- [PHP-FPM Documentation](https://www.php.net/manual/en/install.fpm.php)

### AI Usage & Honest Acknowledgment
In compliance with the 42 AI Instructions, AI assistance was integrated responsibly throughout the development cycle to improve productivity and clarify complex sysadmin concepts.

#### Where AI Helped:
- **PID 1 & Init Behavior**: AI provided explanations on how Linux signals (like `SIGTERM`) are handled when processes run as PID 1 inside containers, helping structure entrypoint scripts with `exec` to avoid orphaned child processes.
- **Entrypoint Script Debugging**: Assisting with conditional checks in MariaDB and WordPress shell initialization scripts (e.g., verifying database readiness before running `wp core install`).
- **NGINX TLS & FastCGI Configuration**: Clarifying exact syntax for `ssl_protocols TLSv1.2 TLSv1.3;` and FastCGI parameter passing to PHP-FPM over port 9000.

#### Manual Understanding & Fixes Required:
- **Docker Named Volume Bind Mount Behavior**: AI initially suggested standard bind mounts (`./srcs/...`), which violated the subject's rule requiring named volumes storing data inside `/home/<LOGIN>/data`. Understanding driver options (`driver_opts: type: none, o: bind`) required reading Docker driver documentation and manual setup.
- **Docker Secrets Mounting**: Ensuring entrypoint scripts read values directly from files under `/run/secrets/` rather than reading environment variables required rewriting standard initialization logic.
- **Peer Validation**: All AI-assisted entrypoint logic and network architectures were reviewed line-by-line and validated with peers to guarantee complete technical comprehension.

---

## Project description

This project uses Docker to package each infrastructure service — NGINX, WordPress with PHP-FPM, and MariaDB — into self-contained images that carry their own runtime, libraries, and configuration. When an application moves from one machine to another, the dependencies that usually differ between hosts travel inside the container, so the stack runs the same way on a development VM and on a peer's evaluation environment. Docker Compose at the root orchestrates building and linking these services without installing them directly on the host operating system.

The project sources are organized under `srcs/requirements/<service>/`, where each service has its own Dockerfile, configuration files, and entrypoint scripts inside a dedicated build context. This layout mirrors the actual container boundaries: `mariadb/`, `nginx/`, and `wordpress/` for the mandatory stack, with additional services under `bonus/`. One service's build never accidentally pulls in another service's files, and the folder structure maps one-to-one to the running containers.

### Main design choices

Each service runs in a dedicated container built from a custom Dockerfile based on Alpine or Debian stable — no pre-built application images are pulled from Docker Hub. Each container runs a single main daemon as PID 1, without process managers or infinite-loop entrypoint hacks. NGINX is the only mandatory service that publishes a port to the host (443 over TLSv1.2 or TLSv1.3), acting as the sole entrypoint to the application stack. MariaDB and WordPress PHP-FPM communicate over the internal `inception` bridge network and are not directly reachable from outside the host.

### Virtual Machines vs Containers

A virtual machine emulates a full computer: each VM runs its own guest operating system on top of a hypervisor, with virtualized CPU, RAM, disk, and network presented as real hardware. That makes VMs heavy (several gigabytes) and slow to boot (minutes). A container shares the host kernel and isolates a process group using kernel namespaces (PID, mount, network, UTS, IPC) and cgroups for resource limits — no second kernel, no hypervisor, no guest OS boot sequence. Containers are lightweight (megabytes), start in seconds, and allow one machine to run far more instances than VMs. This project runs inside a dedicated virtual machine as required by the subject, but the application stack itself is containerized with Docker rather than installed directly on the VM's host OS.

### Secrets vs Environment Variables

A `.env` file is plain text containing key-value definitions that Linux does not interpret by itself — Docker Compose reads `srcs/.env`, parses the pairs, and injects them into the container environment at startup. In this project, `.env` holds non-sensitive configuration such as the domain name, database name, and usernames. Actual passwords live in root-level secret files and are mounted by Docker Compose as files at `/run/secrets/<name>` inside containers, not as environment variables. This matters because environment variables are visible via `docker inspect` or `docker exec <container> env`, whereas secrets are not exposed through the process environment. Entrypoint scripts read credentials with commands such as `cat /run/secrets/db_password` rather than referencing an environment variable directly.

### Docker Network vs Host Network

When Docker attaches containers to a user-defined bridge network, each container's network interface connects to a Linux bridge via a virtual ethernet (veth) pair — the same mechanism as the default `docker0` bridge, but using a dedicated bridge for this stack. The `inception` bridge network in `docker-compose.yml` keeps MariaDB (port 3306) and WordPress PHP-FPM (port 9000) reachable only to other containers on that network, with service discovery by container name. Host networking (`network: host`) would place the container in the host's existing network namespace, sharing its interfaces, IP addresses, and localhost — meaning MariaDB's port 3306 would bind directly on the host with no Docker-level containment. The subject forbids host networking; only NGINX explicitly publishes port 443 to the host, enforcing the requirement that NGINX is the sole entrypoint at the networking layer.

### Docker Volumes vs Bind Mounts

Docker's model treats containers as disposable: they own processes and temporary state, while persistent data belongs elsewhere. Bind mounts map a host path directly into a container and are suited to source code and configuration during development. Named volumes are managed by Docker's volume subsystem — created, tracked, and listed via `docker volume ls` — and are suited to databases and user-generated content that must survive container recreation. This project's two mandatory volumes (`mariadb_data` and `wordpress_data`) use `driver: local` with `driver_opts: { type: none, o: bind, device: /home/<LOGIN>/data/... }`. This remains a genuine Docker-managed named volume: it appears in `docker volume ls`, has metadata via `docker volume inspect`, and its lifecycle is managed by Docker. It is not the forbidden pattern of writing a host path directly into a service's `volumes:` list without a named-volume declaration. The `driver_opts` tell Docker's volume driver where on the host to physically store the named volume's data, satisfying both the subject requirement to use Docker named volumes and the requirement to store data under `/home/<LOGIN>/data`.
