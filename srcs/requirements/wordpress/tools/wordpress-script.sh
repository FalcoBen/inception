#!/bin/bash
set -e

WP_PATH="/var/www/html"

# ---- Secrets ----
MYSQL_PASSWORD=$(cat /run/secrets/db_password)
WP_ADMIN_PASSWORD=$(cat /run/secrets/db_admin_password)
WP_USER_PASSWORD=$(cat /run/secrets/wp_user_password)

# ---- Wait for MariaDB to be reachable over the network ----
until nc -z mariadb 3306; do
    echo "[entrypoint] Waiting for MariaDB..."
    sleep 1
done

# until nc -z redis 6379; do
#     echo "[entrypoint] Waiting for Redis..."
#     sleep 1
# done

# ---- First boot check ----
if [ ! -f "$WP_PATH/wp-config.php" ]; then
    echo "[entrypoint] No WordPress install found. Installing..."

    wp core download --path="$WP_PATH" --allow-root --force

    wp config create --path="$WP_PATH" \
        --dbname="${MYSQL_DATABASE}" \
        --dbuser="${MYSQL_USER}" \
        --dbpass="${MYSQL_PASSWORD}" \
        --dbhost="mariadb:3306" \
        --allow-root

    wp core install --path="$WP_PATH" \
        --url="${DOMAIN_NAME}" \
        --title="Inception" \
        --admin_user="${WP_ADMIN_USER}" \
        --admin_password="${WP_ADMIN_PASSWORD}" \
        --admin_email="${WP_ADMIN_EMAIL}" \
        --allow-root

    wp user create "${WP_USER}" "${WP_USER_EMAIL}" \
        --role=author \
        --user_pass="${WP_USER_PASSWORD}" \
        --allow-root
    
    wp plugin install redis-cache --activate --path="$WP_PATH" --allow-root
    wp config set WP_REDIS_HOST redis --path="$WP_PATH" --allow-root
    wp redis enable --path="$WP_PATH" --allow-root

    chown -R www-data:www-data "$WP_PATH"

    echo "[entrypoint] WordPress install complete."
else
    echo "[entrypoint] Existing WordPress install found. Skipping install."
fi

exec php-fpm8.2 -F








# # Wait for Redis
# until nc -z -v -w30 redis 6379; do
#     echo "Waiting for Redis connection..."
#     sleep 3
# done


# Wait for Redis i ofound this in my teammate code is it necessary
# until nc -z -v -w30 redis 6379; do
#     echo "Waiting for Redis connection..."
#     sleep 3
# done