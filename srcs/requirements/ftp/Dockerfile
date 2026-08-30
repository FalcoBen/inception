FROM debian:bookworm

RUN apt-get update && apt-get install -y \
    vsftpd \
    && rm -rf /var/lib/apt/lists/*

RUN groupadd -g 33 www-data || true \
    && useradd -o -u 33 -g 33 -d /var/www/html -s /bin/bash ftpuser \
    && echo "ftpuser:ftppassword" | chpasswd

RUN mkdir -p /var/run/vsftpd/empty \
    && mkdir -p /var/www/html

COPY conf/vsftpd.conf /etc/vsftpd.conf

EXPOSE 21 21000-21010

CMD ["vsftpd", "/etc/vsftpd.conf"]




