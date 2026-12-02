# Ambiente de desenvolvimento ASIC no VS Code

Repositório de desenvolvimento do trabalho de ENGG56 (Projeto de Circuitos
Integrados Digitais) com **dev container**: o VS Code abre o projeto dentro de
um container com todo o fluxo pronto (Icarus Verilog, Yosys, OpenROAD/ORFS,
KLayout, GTKWave).

## Como abrir

Instale a extensão **Dev Containers** (`ms-vscode-remote.remote-containers`),
abra a pasta do repositório e use `F1` -> **Dev Containers: Reopen in Container**.

O Dockerfile do toolchain é multi-stage, então a compilação não deixa resíduo na
imagem:

| Estágio   | O que faz                                                                               | Vai para a imagem? |
| --------- | --------------------------------------------------------------------------------------- | ------------------ |
| `builder` | instala o toolchain e **compila** OpenROAD (Bazel), Yosys e kepler-formal               | não                |
| `runtime` | Ubuntu 24.04 + bibliotecas de runtime + binários + só o necessário do fluxo de trabalho | **sim (~1,3 GB)**  |

Para construir a imagem do toolchain (a compilação do OpenROAD e Yosys; leva de
~30 min a algumas horas, dependendo de CPU e RAM; só precisa ser refeita quando
o `Dockerfile` ou os `packages-*.txt` mudam):

## Comandos

O terminal abre na raiz (`~/ENGG56`, prompt `usuário:ENGG56/`). Os makefiles
do guia ficam em `Exemplo/`, então entre na pasta antes (`cd Exemplo`):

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
fluxo completo; `Ctrl+Shift+P` -> *Tasks: Run Task* lista todos.

## Interface gráfica

GTKWave, `openroad -gui` e KLayout precisam de X11. O dev container já monta
`/tmp/.X11-unix` e repassa `DISPLAY`:

* **Linux**: funciona direto (rode `xhost +local:` se recusar).

## Documentos

* [docs/ENGG56 - Trabalho 2026-2.pdf](docs/ENGG56%20-%20Trabalho%202026-2.pdf) - enunciado
* [docs/Guia de Utilização.pdf](docs/Guia%20de%20Utiliza%C3%A7%C3%A3o.pdf) - guia do fluxo
