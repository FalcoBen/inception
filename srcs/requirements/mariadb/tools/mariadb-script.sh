#!/bin/bash

set -e

mkdir -p /run/mysqld
chown mysql:mysql /run/mysqld

DATADIR="/var/lib/mysql"

# ---- Read secrets from files (never from plain env vars) ----
MYSQL_USER_PASSWORD=$(cat /run/secrets/db_password)
MYSQL_ROOT_PASSWORD=$(cat /run/secrets/db_root_password)
MYSQL_ADMIN_PASSWORD=$(cat /run/secrets/db_admin_password)

# ---- Non-secret config still comes from .env / plain env vars ----
# MYSQL_DATABASE, MYSQL_USER, MYSQL_ADMIN_USER expected to be set already

if [ ! -d "$DATADIR/mysql" ]; then
    echo "[entrypoint] No existing database found. Initializing..."

    mariadb-install-db --user=mysql --datadir="$DATADIR" --skip-test-db

    mariadbd --user=mysql --datadir="$DATADIR" &

    until mariadb-admin ping --silent 2>/dev/null; do
        echo "[entrypoint] Waiting for MariaDB to be ready..."
        sleep 1
    done

    mariadb -u root <<-EOSQL
        ALTER USER 'root'@'localhost' IDENTIFIED BY '${MYSQL_ROOT_PASSWORD}';
        CREATE DATABASE IF NOT EXISTS \`${MYSQL_DATABASE}\`;
        CREATE USER IF NOT EXISTS '${MYSQL_USER}'@'%' IDENTIFIED BY '${MYSQL_USER_PASSWORD}';
        GRANT ALL PRIVILEGES ON \`${MYSQL_DATABASE}\`.* TO '${MYSQL_USER}'@'%';
        CREATE USER IF NOT EXISTS '${MYSQL_ADMIN_USER}'@'%' IDENTIFIED BY '${MYSQL_ADMIN_PASSWORD}';
        GRANT ALL PRIVILEGES ON *.* TO '${MYSQL_ADMIN_USER}'@'%' WITH GRANT OPTION;
        FLUSH PRIVILEGES;
EOSQL

    mariadb-admin -u root -p"${MYSQL_ROOT_PASSWORD}" shutdown

    echo "[entrypoint] Initialization complete."
else
    echo "[entrypoint] Existing database found. Skipping initialization."
fi

exec mariadbd --user=mysql --datadir="$DATADIR"