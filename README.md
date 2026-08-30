# Inception

*This project has been created as part of the 42 curriculum by <LOGIN>.*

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

## Project Description

### Technical Architecture & Design Choices
The infrastructure is built around security, isolation, and process minimalism:
- **Operating System Base**: Built entirely using custom Dockerfiles based on Alpine/Debian stable distributions. No pre-built application images from DockerHub are used.
- **Process Isolation**: Each container runs a single main service daemon as PID 1 without process managers (like `systemd` or `supervisord`) or infinite loop hacks (`tail -f`, `sleep infinity`).
- **Single Entrypoint**: Only NGINX exposes port 443 to the host machine. MariaDB (port 3306) and WordPress PHP-FPM (port 9000) are fully isolated inside the Docker network.

### Comparative Conceptual Analysis

#### Virtual Machines vs Docker Containers
- **Virtual Machines (VMs)**: Hypervisor-based virtualization where each VM runs a full guest operating system with dedicated kernel memory, virtualized hardware drivers, and high resource overhead. Startup times take tens of seconds to minutes, and resource allocation is rigid.
- **Docker Containers**: Operating-system-level virtualization sharing the host system's Linux kernel. Containers isolate processes using kernel namespaces (pid, net, ipc, mnt, uts) and constrain resource usage using control groups (`cgroups`). They start almost instantly, consume minimal memory, and offer bare-metal execution performance.
- **Reasoned Perspective**: VMs provide strong security isolation boundaries suitable for multi-tenant cloud environments, whereas containers provide lightweight application packaging and consistency across development and production.

#### Secrets vs Environment Variables
- **Environment Variables**: Key-value pairs injected directly into container process environments (`srcs/.env`). They are readable via `docker inspect`, visible in process listings (`ps aux`), and frequently leaked into application logs or error backtraces.
- **Docker Secrets**: Sensitive files mounted in-memory (via `tmpfs`) at `/run/secrets/<secret_name>` inside the container at runtime. Passwords are never stored in image layers, environment blocks, or persistent disk layers.
- **Reasoned Perspective**: Environment variables are ideal for non-sensitive runtime parameters (such as domain names or database names). Secrets are mandatory for credentials (passwords, private keys) because they isolate sensitive data from the process environment inspection interface.

#### Docker Network vs Host Network
- **Host Network (`network: host`)**: The container shares the host system's network namespace directly, bypassing network isolation. Container services bind directly to host ports, creating security risks and port collision conflicts.
- **Docker Network (Custom Bridge)**: A software-defined virtual bridge isolated within the Docker daemon. Containers receive internal IP addresses and can only communicate with other containers attached to the same network. Service discovery is provided via built-in DNS using service names (e.g., `wordpress:9000`, `mariadb:3306`).
- **Reasoned Perspective**: Using a custom bridge network enforces strict network encapsulation. It guarantees that database and application backend ports are inaccessible from outside the host machine, leaving port 443 on NGINX as the sole entry point.

#### Docker Volumes vs Bind Mounts
- **Bind Mounts**: Direct mapping of an arbitrary file or directory from the host filesystem into a container (`/path/on/host:/path/in/container`). The host manages permissions and storage structure directly, bypassing Docker's volume management subsystem.
- **Docker Named Volumes**: Storage managed directly by Docker's volume subsystem, referenced by a logical name across Compose configurations.
- **Precision Clarification on `driver_opts: type: none, o: bind`**:
  A common misconception is that configuring a named volume with `driver_opts: type: none, o: bind, device: /home/<LOGIN>/data/...` makes it a standard bind mount. **This is incorrect.** 
  - Technically, it remains a **Docker Named Volume** managed by the Docker volume lifecycle engine.
  - Docker tracks it in its volume directory (`/var/lib/docker/volumes/`), maintains metadata control, and applies Docker volume lifecycle commands (`docker volume ls`, `docker volume rm`).
  - The `driver_opts` parameter simply instructs Docker's volume driver to back the named volume's storage using a local bind mount point (`/home/<LOGIN>/data/...`) instead of allocating space inside default Docker internal storage. It combines explicit host path control with formal Docker named volume management semantics.
