#!/bin/bash
set -e

until nc -z -v -w30 mariadb 3306; do
    echo "Waiting for MariaDB connection..."
    sleep 3
done

cd /var/www/html

if [ ! -f "wp-config.php" ]; then
    if [ ! -f "wp-settings.php" ]; then
        echo "Downloading WordPress core..."
        wp core download --allow-root
    fi

    echo "Creating wp-config.php..."
    wp config create \
        --dbname="${MYSQL_DATABASE}" \
        --dbuser="${MYSQL_USER}" \
        --dbpass="${MYSQL_PASSWORD}" \
        --dbhost="mariadb:3306" \
        --allow-root

    echo "Installing WordPress..."
    wp core install \
        --url="https://${DOMAIN_NAME}" \
        --title="Inception 1337" \
        --admin_user="${WP_ADMIN_USER}" \
        --admin_password="${WP_ADMIN_PASSWORD}" \
        --admin_email="${WP_ADMIN_EMAIL}" \
        --skip-email \
        --allow-root

    echo "Creating secondary non-admin user..."
    wp user create \
        "${WP_USER}" \
        "${WP_USER_EMAIL}" \
        --role=author \
        --user_pass="${WP_USER_PASSWORD}" \
        --allow-root
fi

echo "WordPress setup completed."
exec php-fpm7.4 -F
