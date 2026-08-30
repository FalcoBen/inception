FROM debian:bookworm

RUN apt-get update && apt-get install -y \
    python3

COPY site/ /var/www/static

WORKDIR /var/www/static

EXPOSE 8080

CMD ["python3", "-m", "http.server", "8080"]