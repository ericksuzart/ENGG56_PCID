#!/usr/bin/env bash
# Executado uma unica vez, na criacao do container.
set -euo pipefail
cd "${WORKSPACE:-/home/asic/ENGG56}"

echo "== preparando o projeto =="
mkdir -p Exemplo/Simulacao Exemplo/SinteseLogica Exemplo/SinteseFisica
git config --global --add safe.directory "${PWD}" 2>/dev/null || true

cat <<'EOF'

  Ambiente pronto. Comandos mais usados (dentro de Exemplo/):

    make -f Makefile.simulation run      # simula e abre GTKWave
    make -f Makefile.synth view_rtl      # RTL otimizado no Yosys
    make -f Makefile.physical synth      # sintese do ORFS
    make -f Makefile.physical finish     # flow fisico completo + GDS
    make -f Makefile.physical gui        # layout no OpenROAD

  No VS Code: Ctrl+Shift+B abre as tasks do projeto.

EOF
