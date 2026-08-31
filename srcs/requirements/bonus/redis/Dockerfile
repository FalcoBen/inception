FROM debian:bookworm

RUN apt-get update && apt-get install -y \
    redis-server

EXPOSE 6379

CMD ["redis-server", "--bind", "0.0.0.0", "--protected-mode", "no"]



# FROM debian:bookworm

# RUN apt-get update && apt-get install -y \
#     redis-server \
#     && rm -rf /var/lib/apt/lists/*

# # Copy custom config
# COPY conf/redis.conf /etc/redis/redis.conf

# # Create data directory and set permissions
# RUN mkdir -p /data && chown redis:redis /data

# EXPOSE 6379

# # Run Redis in foreground (PID 1 friendly)
# CMD ["redis-server", "/etc/redis/redis.conf"]