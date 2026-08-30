# NAME = inception

# all: prepare up

# prepare:
# 	@mkdir -p /home/fbenalla/data/wordpress
# 	@mkdir -p /home/fbenalla/data/mariadb
# 	@mkdir -p /home/fbenalla/data/redis
# 	@mkdir -p /home/fbenalla/data/portainer

# up:
# 	@docker compose -f srcs/docker-compose.yml up -d --build

# down:
# 	@docker compose -f srcs/docker-compose.yml down

# clean: down
# 	@docker system prune -a --force

# fclean: clean
# 	@sudo rm -rf /home/fbenalla/data/wordpress/*
# 	@sudo rm -rf /home/fbenalla/data/mariadb/*
# 	@sudo rm -rf /home/fbenalla/data/redis/*
# 	@docker volume rm $$(docker volume ls -q) 2>/dev/null || true

# re: fclean all

# .PHONY: all prepare up down clean fclean re


all:
	docker compose -f srcs/docker-compose.yml up --build -d

down:
	docker compose -f srcs/docker-compose.yml down

clean: down
	docker system prune -f

fclean: clean
	sudo rm -rf /home/fbenalla/data/mariadb/* /home/fbenalla/data/wordpress/*

re: fclean all

.PHONY: all down clean fclean re