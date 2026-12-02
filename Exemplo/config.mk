# Configuração do projeto
# Escolha uma plataforma que exista em $(ORFS_FLOW)/platforms.
# Exemplos comuns: nangate45, sky130hd. A disponibilidade depende da instalacao.
export PLATFORM = nangate45
export DESIGN_NAME = contador

# Diretório raiz do projeto: a pasta deste arquivo. Não depende do usuário nem
# de onde o repositório foi clonado (dentro do container ele fica em ~/ENGG56).
PROJECT_DIR := $(patsubst %/,%,$(dir $(abspath $(lastword $(MAKEFILE_LIST)))))

# Arquivo RTL
export VERILOG_FILES = $(PROJECT_DIR)/SystemVerilog/contador.sv

# Restrições temporais
export SDC_FILE = $(PROJECT_DIR)/contador.sdc

# Diretório de trabalho do OpenROAD
# Todos os resultados, relatórios e logs serão armazenados aqui
export WORK_HOME = $(PROJECT_DIR)/SinteseLogica

# Dimensoes do DIE e do CORE (micrometros)
export DIE_AREA = 0 0 100 100
export CORE_AREA = 10 10 90 90

# Restricoes de posicionamento dos pinos
export IO_CONSTRAINTS = $(PROJECT_DIR)/io_constraints.tcl

