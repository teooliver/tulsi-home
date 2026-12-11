# Run Tulsi locally. `make help` lists the targets.
# The logic lives in scripts/; these targets are shortcuts to it.

SVC := ./scripts/services.sh
SERVICES := db observability backend web

.DEFAULT_GOAL := help
.PHONY: help board up down restart status $(foreach s,$(SERVICES),$(s) $(s)-up $(s)-down $(s)-restart $(s)-logs)

help: ## List the targets
	@echo "Everything (db -> observability -> backend -> web):"
	@echo "  make up | down | restart | status"
	@echo ""
	@echo "One service ($(SERVICES)):"
	@echo "  make <service>-up | <service>-down | <service>-restart | <service>-logs"
	@echo "  make <service>            same as <service>-up"
	@echo ""
	@echo "Examples: make db-up, make backend-restart, make web-logs"
	@echo ""
	@echo "Tickets:"
	@echo "  make board                archive finished Tickets, regenerate tickets/BOARD.md"

up:      ; @$(SVC) up all
down:    ; @$(SVC) down all
restart: ; @$(SVC) restart all
status:  ; @$(SVC) status all

board:   ; @./scripts/board.sh

$(SERVICES): %: %-up
$(addsuffix -up,$(SERVICES)):      ; @$(SVC) up $(@:-up=)
$(addsuffix -down,$(SERVICES)):    ; @$(SVC) down $(@:-down=)
$(addsuffix -restart,$(SERVICES)): ; @$(SVC) restart $(@:-restart=)
$(addsuffix -logs,$(SERVICES)):    ; @$(SVC) logs $(@:-logs=)
