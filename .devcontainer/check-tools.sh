#!/usr/bin/env bash
# Executado a cada vez que o container inicia (equivalente ao
# postStartCommand do repositorio de referencia).
echo "== ferramentas do fluxo =="
printf '  %-12s %s\n' iverilog "$(iverilog -V 2>&1 | head -1)"
printf '  %-12s %s\n' vvp      "$(vvp -V 2>&1 | head -1)"
printf '  %-12s %s\n' yosys    "$(yosys -V 2>&1 | head -1)"
printf '  %-12s %s\n' openroad "$(openroad -version 2>&1 | head -1)"
printf '  %-12s %s\n' klayout  "$(klayout -v 2>&1 | head -1)"
printf '  %-12s %s\n' gtkwave  "$(dpkg-query -W -f='$'"{Version}" gtkwave 2>/dev/null || echo '?')"
echo
