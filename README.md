# ENGG56 — Ambiente de desenvolvimento ASIC no VS Code

Repositório de desenvolvimento do trabalho de ENGG56 (Projeto de Circuitos
Integrados Digitais) com **dev container**: o VS Code abre o projeto dentro de
um container com todo o fluxo pronto (Icarus Verilog, Yosys, OpenROAD/ORFS,
KLayout, GTKWave), sem precisar manter a VM de 19 GB.

Estrutura inspirada em [taffarel55/verilog-development](https://github.com/taffarel55/verilog-development):
`.devcontainer/Dockerfile` + `devcontainer.json`, extensões e settings do
VS Code, e scripts de ciclo de vida.

## Como abrir

Instale a extensão **Dev Containers** (`ms-vscode-remote.remote-containers`),
abra a pasta do repositório e use `F1` → **Dev Containers: Reopen in Container**.

O `devcontainer.json` usa o `docker-compose.yml`, que declara `image` e
`build` para a **mesma imagem** (`asic-flow:24.04`). O comportamento é:

| Situação | O que acontece | Tempo |
|---|---|---|
| A imagem **já existe** na máquina | usa a imagem | segundos |
| A imagem **não existe** | compila pelo `.devcontainer/Dockerfile` e grava com esse nome | 30–90 min na primeira vez |

Como o Dockerfile é multi-stage, a compilação não deixa resíduo na imagem:

| Estágio | O que faz | Vai para a imagem? |
|---|---|---|
| `builder` | instala o toolchain e **compila** OpenROAD (Bazel), Yosys e kepler-formal | não |
| `runtime` | Ubuntu 24.04 + bibliotecas de runtime + binários + só o necessário do fluxo | **sim (~1,3 GB)** |

Para forçar recompilação mesmo com a imagem presente (por exemplo depois de
mudar o Dockerfile):

```bash
docker compose -f .devcontainer/docker-compose.yml build
```

Para conferir qual imagem será usada, sem abrir o VS Code:

```bash
docker compose -f .devcontainer/docker-compose.yml config | grep image:
```

## O que entra na imagem (e o que não entra)

**Entra** — só o que os comandos do guia usam:

| Item | Tamanho |
|---|---|
| `openroad` | 143 MB |
| `yosys` + `yosys-abc` | 76 MB |
| `kepler-formal` (+ libs `naja`) | 64 MB |
| `flow/`: Makefile, `scripts/`, `util/`, `platforms/nangate45` + `common` | 12 MB |
| KLayout 0.30.12 | 220 MB |
| Icarus Verilog, GTKWave, Graphviz, xdot, Python, Tcl, make | ~150 MB |
| bibliotecas de runtime (levantadas por `ldd` dos binários) | ~250 MB |

**Não entra:**

* arquivos do workspace (projeto `Exemplo/`, PDFs) — o dev container monta o
  repositório em `/home/asic/ENGG56` quando abre;
* compiladores, headers, `cmake`, `ninja`, fontes do ORFS e histórico do git;
* `flow/designs` (264 MB) e as outras plataformas (783 MB) — só Nangate45, que
  é a do `config.mk`. Para usar outra plataforma, copie a pasta dela para
  `$FLOW_HOME/platforms` dentro do container.

Resultado: **1,3 GB** (a versão anterior, com toolchain e fluxo completo,
ficava em 3,5 GB).

## Por que compilar do zero é caro

Medido na VM da disciplina (4 vCPUs):

* `git clone` do ORFS + submódulos: **4,2 GB**, dos quais **2,5 GB são o
  `.git`**, que não é usado em nada;
* cache do Bazel durante o build: alguns GB;
* o `openroad` é um binário C++ grande (143 MB), com Qt5, Boost, Cap'nProto,
  TBB e OR-Tools — o Bazel compila tudo estaticamente;
* do início do Bazel (03:57) ao fim do build (05:16): **~79 min**;
* pico de disco no Docker: **~10–15 GB** (minha estimativa anterior de 30 GB
  era margem grande demais).

Depois do build, nada disso vai para a imagem: só os 282 MB de binários.

## Estrutura

```
.
├── .devcontainer/
│   ├── Dockerfile            # builder (compila, descartado) + runtime (~1,3 GB)
│   ├── packages-build.txt    # pacotes usados só na compilação
│   ├── packages-runtime.txt  # pacotes de runtime, levantados com ldd
│   ├── devcontainer.json     # configuração do dev container
│   ├── docker-compose.yml    # image + build: usa a imagem se existir, senão compila
│   ├── post-create.sh        # cria pastas de resultado
│   └── check-tools.sh        # versões das ferramentas a cada start
├── .vscode/tasks.json        # todos os comandos do guia como Tasks
├── Exemplo/                  # projeto do guia (SystemVerilog + Makefiles)
├── docs/                     # enunciado e guia em PDF
└── Makefile                  # atalhos: make sim | flow | gui | reports
```

O container monta este repositório em `/home/asic/ENGG56`, que é exatamente o
caminho que os Makefiles da disciplina esperam (`PROJECT_DIR`) — nada precisa
ser editado.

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

Ou pela raiz: `make sim`, `make flow`, `make gui`, `make reports`, `make clean`.

Os mesmos comandos estão como **Tasks** do VS Code: `Ctrl+Shift+B` roda o
fluxo completo; `Ctrl+Shift+P` → *Tasks: Run Task* lista todos.

## Interface gráfica

GTKWave, `openroad -gui` e KLayout precisam de X11. O dev container já monta
`/tmp/.X11-unix` e repassa `DISPLAY`:

* **Linux**: funciona direto (rode `xhost +local:` se recusar).
* **Windows**: use WSLg ou um servidor X (VcXsrv/X410) e ajuste `DISPLAY`.
* **macOS**: instale XQuartz e rode `xhost +localhost`.

Sem display tudo continua funcionando: a imagem usa
`QT_QPA_PLATFORM=offscreen` por padrão e só os alvos gráficos trocam para
`xcb`. (Forçar `xcb` globalmente faz o passo `6_report` do ORFS abortar.)

## Resultados

| Etapa | Diretório |
|---|---|
| Simulação | `Exemplo/Simulacao/` (VCD) |
| Síntese lógica | `Exemplo/SinteseLogica/` |
| Implementação física | `Exemplo/SinteseFisica/results/nangate45/contador/base/` (`6_final.gds`, `.def`, `.odb`) |
| Relatórios | `Exemplo/SinteseFisica/reports/…` |

Ficam no repositório montado (aparecem no seu host) e seguem entre execuções.
Estão no `.gitignore` por serem gerados.

## Documentos

* [docs/ENGG56 - Trabalho 2026-2.pdf](docs/ENGG56%20-%20Trabalho%202026-2.pdf) — enunciado
* [docs/Guia de Utilização.pdf](docs/Guia%20de%20Utiliza%C3%A7%C3%A3o.pdf) — guia do fluxo

## Notas sobre a imagem

* Commit fixado: ORFS `f52850725` (26Q4-174), com os submódulos
  correspondentes de OpenROAD, Yosys e kepler-formal.
* KLayout vem do `.deb` oficial 0.30.12 (o do Ubuntu é 0.28.16), igual ao que
  o ORFS instala.
* O binário do kepler-formal usado na imagem derivada da VM tem RUNPATH antigo
  (`/home/asic/...`), por isso a imagem define `LD_LIBRARY_PATH` para a pasta
  `lib` dele.
* A imagem final tem ~3 GB; o estágio de compilação não vai para o resultado.