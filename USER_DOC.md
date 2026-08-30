# Inception — User & Administrator Documentation

This document provides a clear, plain-language guide for administrators and users operating the Inception infrastructure.

---

## 1. Overview of Services

The infrastructure consists of three core services running inside isolated containers:

- **NGINX**: The web server and secure reverse proxy. It listens for incoming web traffic on HTTPS (port 443), secures connections with SSL/TLS encryption, and routes dynamic PHP requests to WordPress.
- **WordPress (+ PHP-FPM)**: The content management system executing dynamic application code via PHP FastCGI Process Manager (PHP-FPM). It generates web pages and communicates with MariaDB to store and retrieve site content.
- **MariaDB**: The relational database management system. It securely stores all WordPress site data, tables, user profiles, and administrative settings.

---

## 2. Managing the Infrastructure (Start / Stop)

All operations are managed from the root directory using simple `make` commands.

### Starting the Services
To build images (if not built) and start all services in the background:
```bash
make
# or
make up
```

### Stopping the Services
To gracefully stop all running containers without deleting persistent site data:
```bash
make down
```

### Cleaning Up
- To stop containers and remove Docker images/networks:
  ```bash
  make clean
  ```
- To perform a complete reset (warning: deletes all stored database and website content):
  ```bash
  make fclean
  ```

---

## 3. Accessing the Website and Admin Panel

### Website Access
Open your web browser and navigate to:
```
https://<DOMAIN_NAME>
```
*(Example: `https://<LOGIN>.42.fr`)*

> **Note**: Because the project uses a self-signed SSL certificate, your browser will display a security warning (e.g., "Your connection is not private"). Click **Advanced** and choose **Proceed to site** to continue.

### Administration Panel Access
To access the WordPress Dashboard:
```
https://<DOMAIN_NAME>/wp-admin
```

---

## 4. Locating and Managing Credentials

To maintain strict security standards, no plain-text passwords are stored in source code, Dockerfiles, or container environment variables.

### How Credentials Are Stored
- Secret files reside on the host machine inside the local root directory `secrets/` (which is excluded from Git tracking):
  - `secrets/db_password.txt`: Database user password.
  - `secrets/db_root_password.txt`: MariaDB administrative root password.
  - `secrets/credentials.txt`: WordPress user and administrator account passwords.
- Inside running containers, these files are automatically mounted into memory at the secure path:
  ```
  /run/secrets/<secret_file_name>
  ```

### Managing Credentials
- To update or view administrative parameters safely, inspect or edit the files in the host `secrets/` folder.
- Never commit files inside `secrets/` to repository history.

---

## 5. System Health & Status Verification

You can verify that the system is operating correctly using standard Docker commands:

### 1. Check Running Containers
Execute the following command on the host:
```bash
docker compose -f srcs/docker-compose.yml ps
```
**Expected Output**: All three containers (`nginx`, `wordpress`, `mariadb`) should display a status of `Up`.

### 2. Inspect Service Logs
Check container log streams for operational errors:
```bash
# NGINX logs
docker compose -f srcs/docker-compose.yml logs nginx

# WordPress logs
docker compose -f srcs/docker-compose.yml logs wordpress

# MariaDB logs
docker compose -f srcs/docker-compose.yml logs mariadb
```

### 3. Verification via Command Line (`curl`)
Test that NGINX responds securely over HTTPS port 443:
```bash
curl -kI https://<DOMAIN_NAME>
```
**Expected Output**: `HTTP/1.1 200 OK` or `HTTP/2 200`.

### 4. Database Connection Test
Verify that WordPress can reach MariaDB across the internal network:
```bash
docker compose -f srcs/docker-compose.yml exec wordpress ping -c 2 mariadb
```
