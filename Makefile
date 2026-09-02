NAME = inception

all: prepare up

prepare:
	@mkdir -p /home/fbenalla/data/wordpress
	@mkdir -p /home/fbenalla/data/mariadb
	@mkdir -p /home/fbenalla/data/portainer

up:
	@docker compose -f srcs/docker-compose.yml up -d --build

down:
	@docker compose -f srcs/docker-compose.yml down

clean: down
	@docker system prune -a --force

fclean: clean
	@sudo rm -rf /home/fbenalla/data/wordpress/*
	@sudo rm -rf /home/fbenalla/data/mariadb/*
	@sudo rm -rf /home/fbenalla/data/portainer/*
	@docker volume rm $$(docker compose -f srcs/docker-compose.yml config --volumes) 2>/dev/null || true

re: fclean all

.PHONY: all prepare up down clean fclean re