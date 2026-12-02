# Atalhos para o projeto em Exemplo/ e para o dev container.
# Uso: make sim | make flow | make gui | make clean | make image
.EXEMPLO = $(CURDIR)/Exemplo
.DEFAULT_GOAL := help

.PHONY: help image sim run synth view flow place route finish gui reports clean

help:
	@echo "Alvos disponiveis:"
	@echo "  make sim      - simulacao (Icarus) e abre GTKWave"
	@echo "  make synth    - sintese logica pelo ORFS"
	@echo "  make flow     - fluxo fisico completo (synth..finish) + relatorios"
	@echo "  make gui      - abre o layout no OpenROAD"
	@echo "  make reports  - mostra WNS/TNS/slack"
	@echo "  make clean    - limpa simulacao, sintese e fisico"
	@echo "  make image    - imagem do toolchain do dev container"

sim:
	$(MAKE) -C $(.EXEMPLO) -f Makefile.simulation run

synth:
	$(MAKE) -C $(.EXEMPLO) -f Makefile.physical synth

flow:
	$(MAKE) -C $(.EXEMPLO) -f Makefile.physical synth
	$(MAKE) -C $(.EXEMPLO) -f Makefile.physical floorplan
	$(MAKE) -C $(.EXEMPLO) -f Makefile.physical place
	$(MAKE) -C $(.EXEMPLO) -f Makefile.physical cts
	$(MAKE) -C $(.EXEMPLO) -f Makefile.physical grt
	$(MAKE) -C $(.EXEMPLO) -f Makefile.physical route
	$(MAKE) -C $(.EXEMPLO) -f Makefile.physical finish
	$(MAKE) -C $(.EXEMPLO) -f Makefile.physical reports

gui:
	$(MAKE) -C $(.EXEMPLO) -f Makefile.physical gui

reports:
	$(MAKE) -C $(.EXEMPLO) -f Makefile.physical reports

clean:
	-$(MAKE) -C $(.EXEMPLO) -f Makefile.simulation clean
	-$(MAKE) -C $(.EXEMPLO) -f Makefile.synth clean
	-$(MAKE) -C $(.EXEMPLO) -f Makefile.physical clean

TOOLCHAIN_IMAGE := $(shell sed -n 's/^ARG DEV_BASE_IMAGE=//p' .devcontainer/Dockerfile)

image:
	@test -n "$(TOOLCHAIN_IMAGE)" || { \
		echo "erro: ARG DEV_BASE_IMAGE nao encontrado em .devcontainer/Dockerfile" >&2; \
		exit 1; \
	}
	docker build --target runtime -t $(TOOLCHAIN_IMAGE) -f .devcontainer/Dockerfile .devcontainer
