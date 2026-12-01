# ENGG56 — Ambiente de desenvolvimento ASIC no VS Code

Repositório de desenvolvimento do trabalho de ENGG56 (Projeto de Circuitos
Integrados Digitais) com **dev container**: o VS Code abre o projeto dentro de
um container com todo o fluxo pronto (Icarus Verilog, Yosys, OpenROAD/ORFS,
KLayout, GTKWave), sem precisar manter a VM de 19 GB.

Estrutura inspirada em [taffarel55/verilog-development](https://github.com/taffarel55/verilog-development):
`.devcontainer/Dockerfile` + `devcontainer.json`, extensões e settings do
VS Code, e scripts de ciclo de vida.

## Duas formas de abrir

### A) Construindo a imagem pelo Dockerfile do repositório (reproduzível)

O `.devcontainer/Dockerfile` instala o toolchain e **compila** OpenROAD, Yosys e
kepler-formal a partir do commit fixado do OpenROAD Flow Scripts.

* Primeira construção: **~30 GB de disco** e **30–90 min** (depende da CPU).
* Nas próximas aberturas, usa cache — segundos.

```bash
# pré-construir à mão (opcional; o VS Code faz o mesmo)
docker build -t engg56-dev:latest \
  --build-arg UID=$(id -u) --build-arg GID=$(id -g) .devcontainer
```

Em seguida, no VS Code: `F1` → **Dev Containers: Reopen in Container**.

### B) Reaproveitando uma imagem já construída (rápido)

Se a imagem já existe na máquina (por exemplo, a `asic-flow:24.04` montada a
partir da VM da disciplina), use a configuração em `.devcontainer/imagem/` —
ela não reconstrói nada:

```bash
export ASIC_IMAGE=asic-flow:24.04   # opcional: outra tag
```

O VS Code lista as duas configurações ao abrir a pasta. Se não listar, copie:

```bash
cp .devcontainer/imagem/devcontainer.json .devcontainer/devcontainer.json
```

## Estrutura

```
.
├── .devcontainer/
│   ├── Dockerfile            # Ubuntu 24.04 + ORFS/OpenROAD/Yosys + EDA extras
│   ├── packages.txt          # pacotes apt usados pelo Dockerfile
│   ├── devcontainer.json     # configuração padrão (build)
│   ├── imagem/
│   │   └── devcontainer.json # alternativa: usa imagem existente, sem build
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
