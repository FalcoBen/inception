FROM debian:bookworm

RUN apt-get update && apt-get install -y \
    nginx \
    openssl \
    curl \
    && rm -f /etc/nginx/sites-enabled/default

RUN mkdir -p /etc/nginx/ssl

# Generate a new private key and a self-signed X.509 certificate for your Nginx HTTPS server.
RUN openssl req -x509 -nodes -days 365 -newkey rsa:2048 \
    -out /etc/nginx/ssl/inception.crt \
    -keyout /etc/nginx/ssl/inception.key \
    -subj "/C=MA/ST=Khouribga/L=Khouribga/O=42Network/OU=1337/CN=fbenalla.42.fr"

COPY conf/nginx.conf /etc/nginx/conf.d/default.conf

EXPOSE 443

HEALTHCHECK --interval=10s --timeout=5s --retries=3 \
    CMD curl -k -f https://localhost:443/ || exit 1

CMD ["nginx", "-g", "daemon off;"]

