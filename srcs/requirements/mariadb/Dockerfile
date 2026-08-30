FROM debian:bookworm

RUN apt-get update && apt-get install -y \
    mariadb-server \
    && rm -rf /var/lib/mysql/*


COPY tools/mariadb-script.sh /usr/local/bin/mariadb-script.sh
COPY conf/50-server.cnf /etc/mysql/mariadb.conf.d/50-server.cnf

RUN chmod +x /usr/local/bin/mariadb-script.sh

EXPOSE 3306

HEALTHCHECK --interval=10s --timeout=5s --retries=3 \
    CMD mariadb-admin ping -h localhost --silent || exit 1

ENTRYPOINT ["/usr/local/bin/mariadb-script.sh"]
