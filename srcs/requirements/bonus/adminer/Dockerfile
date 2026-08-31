FROM debian:bookworm

RUN apt-get update && apt-get install -y \
    php8.2-cli \
    php8.2-mysqli \
    curl \
    && rm -rf /var/lib/apt/lists/*

RUN mkdir -p /var/www/adminer

RUN curl -o /var/www/adminer/index.php -sSL https://github.com/vrana/adminer/releases/download/v4.8.1/adminer-4.8.1.php

WORKDIR /var/www/adminer

EXPOSE 8081

CMD ["php", "-S", "0.0.0.0:8081", "-t", "/var/www/adminer"]
