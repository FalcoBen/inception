#!/bin/bash
set -e

FTP_PASSWORD=$(cat /run/secrets/ftp_password)

usermod -d /var/www/html -s /bin/bash www-data

echo "www-data:${FTP_PASSWORD}" | chpasswd

chown -R www-data:www-data /var/www/html

exec /usr/sbin/vsftpd /etc/vsftpd.conf