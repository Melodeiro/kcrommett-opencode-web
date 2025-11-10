# =============================================================================
# OpenCode Web - Makefile
# =============================================================================
# Convenience commands for common Docker operations
# =============================================================================

.PHONY: help build start stop restart logs shell clean backup restore

# Default target
.DEFAULT_GOAL := help

# -----------------------------------------------------------------------------
# Help
# -----------------------------------------------------------------------------
help: ## Show this help message
	@echo "OpenCode Web - Docker Management"
	@echo ""
	@echo "Usage: make [target]"
	@echo ""
	@echo "Available targets:"
	@grep -E '^[a-zA-Z_-]+:.*?## .*$$' $(MAKEFILE_LIST) | sort | awk 'BEGIN {FS = ":.*?## "}; {printf "  \033[36m%-20s\033[0m %s\n", $$1, $$2}'

# -----------------------------------------------------------------------------
# Setup
# -----------------------------------------------------------------------------
init: ## Initialize project (create directories, copy env)
	@echo "Initializing project..."
	@mkdir -p data/{sessions,logs,cache}
	@chmod -R 755 data
	@if [ ! -f .env ]; then cp .env.example .env; echo "Created .env file"; fi
	@echo "Done! Edit .env with your configuration."

# -----------------------------------------------------------------------------
# Docker Operations
# -----------------------------------------------------------------------------
build: ## Build Docker image
	@echo "Building Docker image..."
	docker-compose build

start: ## Start containers
	@echo "Starting containers..."
	docker-compose up -d

stop: ## Stop containers
	@echo "Stopping containers..."
	docker-compose down

restart: ## Restart containers
	@echo "Restarting containers..."
	docker-compose restart

up: init build start ## Full setup and start

# -----------------------------------------------------------------------------
# Monitoring
# -----------------------------------------------------------------------------
logs: ## View logs (follow mode)
	docker-compose logs -f

logs-tail: ## View last 100 log lines
	docker-compose logs --tail=100

status: ## Show container status
	docker-compose ps

health: ## Check health status
	@docker inspect --format='{{.State.Health.Status}}' opencode-web 2>/dev/null || echo "Container not running"

# -----------------------------------------------------------------------------
# Maintenance
# -----------------------------------------------------------------------------
shell: ## Open shell in container
	docker-compose exec opencode-web sh

clean: ## Remove containers and volumes (WARNING: deletes data)
	@echo "WARNING: This will delete all containers and volumes!"
	@read -p "Are you sure? [y/N] " -n 1 -r; \
	echo; \
	if [[ $$REPLY =~ ^[Yy]$$ ]]; then \
		docker-compose down -v; \
		echo "Cleaned up!"; \
	fi

prune: ## Remove unused Docker resources
	docker system prune -f

# -----------------------------------------------------------------------------
# Update
# -----------------------------------------------------------------------------
update: ## Update opencode-web submodule
	@echo "Updating opencode-web submodule..."
	git submodule update --remote opencode-web
	@echo "Done! Run 'make rebuild' to rebuild with new version."

rebuild: build restart ## Rebuild and restart containers

# -----------------------------------------------------------------------------
# Backup & Restore
# -----------------------------------------------------------------------------
backup: ## Backup persistent data
	@echo "Creating backup..."
	@tar -czf backup-$$(date +%Y%m%d-%H%M%S).tar.gz data/
	@echo "Backup created: backup-$$(date +%Y%m%d-%H%M%S).tar.gz"

restore: ## Restore from backup (usage: make restore BACKUP=backup-file.tar.gz)
	@if [ -z "$(BACKUP)" ]; then \
		echo "Error: Specify backup file with BACKUP=filename"; \
		echo "Example: make restore BACKUP=backup-20250110.tar.gz"; \
		exit 1; \
	fi
	@echo "Restoring from $(BACKUP)..."
	@tar -xzf $(BACKUP)
	@echo "Restored! Restart containers with 'make restart'"

# -----------------------------------------------------------------------------
# Development
# -----------------------------------------------------------------------------
dev: ## Start in development mode
	cd opencode-web && bun install && bun run dev

dev-external: ## Start dev mode with external server
	@if [ -z "$(SERVER)" ]; then \
		echo "Error: Specify server URL with SERVER=url"; \
		echo "Example: make dev-external SERVER=http://localhost:4096"; \
		exit 1; \
	fi
	cd opencode-web && bun run dev --external-server $(SERVER)
