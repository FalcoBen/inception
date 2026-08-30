FROM debian:bookworm

RUN apt-get update && apt-get install -y \
    php \
    php-mysql \
    php-cli \
    wget \
    && rm -rf /var/lib/apt/lists/*

# Download the latest single-file Adminer
RUN mkdir -p /var/www/html \
    && wget https://github.com/vrana/adminer/releases/download/v4.8.1/adminer-4.8.1.php \
       -O /var/www/html/index.php \
    && chown -R www-data:www-data /var/www/html

WORKDIR /var/www/html

EXPOSE 8080

# Run PHP built-in server in foreground (PID 1 friendly)
CMD ["php", "-S", "0.0.0.0:8080", "-t", "/var/www/html"]
