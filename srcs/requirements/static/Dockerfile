FROM debian:bookworm

RUN apt-get update && apt-get install -y \
    python3 \
    && rm -rf /var/lib/apt/lists/*

# Copy the static website
COPY website /var/www/html

WORKDIR /var/www/html

EXPOSE 80

# Run a simple static file server
CMD ["python3", "-m", "http.server", "80"]
