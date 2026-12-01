# ENGG56 — Ambiente de desenvolvimento ASIC no VS Code

Repositório de desenvolvimento do trabalho de ENGG56 (Projeto de Circuitos
Integrados Digitais) com **dev container**: o VS Code abre o projeto dentro de
um container com todo o fluxo pronto (Icarus Verilog, Yosys, OpenROAD/ORFS,
KLayout, GTKWave), sem precisar instalar nem manter a VM de 19 GB.

Estrutura inspirada em [taffarel55/verilog-development](https://github.com/taffarel55/verilog-development),
adaptada para o fluxo usado na disciplina.

## Imagem Docker (pré-requisito)

O dev container usa a imagem `asic-flow:24.04`, construída a partir da VM da
disciplina. Se ela ainda não existe nesta máquina:

```bash
cd ~/PCID_VM/docker
docker build -f Dockerfile.prebuilt -t asic-flow:24.04 \
  --build-arg UID=$(id -u) --build-arg GID=$(id -g) .
```

Detalhes (e a variante que compila o OpenROAD do zero) estão no README daquele
projeto. Para usar outra tag: `export ASIC_IMAGE=outra:tag`.

## Abrir no VS Code

1. Instale a extensão **Dev Containers** (`ms-vscode-remote.remote-containers`).
2. Abra esta pasta no VS Code.
3. `F1` → **Dev Containers: Reopen in Container**.

O container monta este repositório em `/home/asic/ENGG56`, que é exatamente o
caminho que os Makefiles da disciplina esperam — nada precisa ser editado.

## Estrutura

```
.
├── .devcontainer/
│   ├── devcontainer.json     # imagem, extensões, settings, mounts
│   ├── post-create.sh        # criação das pastas de resultado
│   └── check-tools.sh        # versões das ferramentas a cada start
├── .vscode/tasks.json        # todos os comandos do guia como Tasks
├── Exemplo/                  # projeto do guia (SystemVerilog + Makefiles)
│   ├── SystemVerilog/contador.sv, tb_contador.sv
│   ├── Makefile.simulation | Makefile.synth | Makefile.physical
│   ├── config.mk, contador.sdc, io_constraints.tcl
├── docs/                     # enunciado e guia em PDF
└── Makefile                  # atalhos: make sim | flow | gui | reports
```

## Comandos

Dentro do container, em `~/ENGG56/Exemplo`:

```bash
make -f Makefile.simulation run      # simula e abre o GTKWave
make -f Makefile.synth view_rtl      # RTL otimizado no Yosys
make -f Makefile.synth view_mapped   # mapeado para Nangate45
make -f Makefile.physical synth      # síntese do ORFS
make -f Makefile.physical finish     # fluxo físico completo (gera GDS)
make -f Makefile.physical gui        # layout no OpenROAD
make -f Makefile.physical reports    # WNS/TNS/slack
```

Ou pela raiz do repositório: `make sim`, `make flow`, `make gui`,
`make reports`, `make clean`.

Os mesmos comandos estão como **Tasks** do VS Code: `Ctrl+Shift+B` roda o
fluxo completo; `Ctrl+Shift+P` → *Tasks: Run Task* lista todos.

## Interface gráfica

GTKWave, `openroad -gui` e KLayout precisam de X11. O `devcontainer.json` já
monta `/tmp/.X11-unix` e repassa `DISPLAY`:

* **Linux**: funciona direto (rode `xhost +local:` se recusar).
* **Windows**: use WSLg ou um servidor X (VcXsrv/X410) e ajuste `DISPLAY`.
* **macOS**: instale XQuartz e rode `xhost +localhost`.

Sem display, todos os alvos de linha de comando continuam funcionando — o
fluxo roda em modo `offscreen`.

## Resultados

Os artefatos vão para (dentro de `Exemplo/`):

| Etapa | Diretório |
|---|---|
| Simulação | `Simulacao/` (VCD) |
| Síntese lógica | `SinteseLogica/` |
| Implementação física | `SinteseFisica/results/nangate45/contador/base/` (`6_final.gds`, `.def`, `.odb`) |
| Relatórios | `SinteseFisica/reports/…` |

Por ficarem no repositório montado, eles aparecem no seu host e continuam lá
entre execuções. Estão no `.gitignore` por serem gerados.

## Documentos

* [docs/ENGG56 - Trabalho 2026-2.pdf](docs/ENGG56%20-%20Trabalho%202026-2.pdf) — enunciado
* [docs/Guia de Utilização.pdf](docs/Guia%20de%20Utiliza%C3%A7%C3%A3o.pdf) — guia do fluxo

## Observação sobre a imagem

A imagem base já traz o exemplo em `/home/asic/ENGG56/Exemplo`; ao montar este
repositório nesse caminho, a versão do container é substituída pela do
repositório — que é a que você edita e versiona.
