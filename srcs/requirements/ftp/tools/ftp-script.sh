#!/bin/bash
set -e

FTP_PASSWORD=$(cat /run/secrets/ftp_password)

# Reuse the existing www-data account (already has UID 33) as the FTP login,
# just give it a usable shell and home directory instead of creating a new user
usermod -d /var/www/html -s /bin/bash www-data

echo "www-data:${FTP_PASSWORD}" | chpasswd

chown -R www-data:www-data /var/www/html

exec /usr/sbin/vsftpd /etc/vsftpd.conf