# FraudStream – das Makefile versteckt die Umgebung.
# ENV=compose (Standard, leichter Weg) oder ENV=k8s (k3d).
# Die Rezepte füllt Block B4 in Phase 1 (Compose) und Phase 2/3 (k3d).

ENV ?= compose

.PHONY: up down crash scale replay slow-bank swagger

up: ## System starten
	@echo "TODO (B4, Phase 1): System starten mit ENV=$(ENV)"
	@exit 1

down: ## System stoppen
	@echo "TODO (B4, Phase 1): System stoppen mit ENV=$(ENV)"
	@exit 1

crash: ## Detector hart beenden (N2)
	@echo "TODO (B4/B1, Phase 3): Detector-Kill mit ENV=$(ENV)"
	@exit 1

scale: ## Detector-Instanzen umstellen (N4), z. B. make scale N=2
	@echo "TODO (B4/B1, Phase 3): Skalierung auf N=$(N) mit ENV=$(ENV)"
	@exit 1

replay: ## Lesetabellen löschen und neu aufbauen (N3)
	@echo "TODO (B4/B2, Phase 3): Replay mit ENV=$(ENV)"
	@exit 1

slow-bank: ## Bank-Attrappe langsam stellen (N8)
	@echo "TODO (B4/B3, Phase 3): langsame Bank mit ENV=$(ENV)"
	@exit 1

swagger: ## Swagger-Oberflächen öffnen
	@echo "TODO (B4, Phase 1): Swagger öffnen mit ENV=$(ENV)"
	@exit 1
