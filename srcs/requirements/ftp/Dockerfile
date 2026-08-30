FROM debian:bookworm

RUN apt-get update && apt-get install -y \
    vsftpd \
    && rm -rf /var/lib/apt/lists/*

COPY conf/vsftpd.conf /etc/vsftpd.conf
COPY tools/ftp-script.sh /usr/local/bin/ftp-script.sh
RUN chmod +x /usr/local/bin/ftp-script.sh

EXPOSE 21 21100-21110

ENTRYPOINT ["/usr/local/bin/ftp-script.sh"]