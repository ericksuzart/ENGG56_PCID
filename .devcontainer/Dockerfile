# syntax=docker/dockerfile:1.7
###############################################################################
# Imagem de desenvolvimento do fluxo ASIC (ENGG56).
#
# Dois estagios:
#   builder - instala o toolchain e COMPILA OpenROAD, Yosys e kepler-formal.
#             Nao vai para a imagem final.
#   runtime - Ubuntu 24.04 + apenas as bibliotecas de runtime + os binarios e
#             os arquivos do fluxo usados pelos comandos do guia. ~1.6 GB.
#
# Os arquivos do workspace (projeto, PDFs) NAO entram na imagem: o dev
# container monta o repositorio em /home/asic/ENGG56.
#
# Custo do build: a primeira construcao compila ~1,5 milhao de linhas de C++
# (OpenROAD via Bazel) e leva 30-90 min dependendo da CPU; ~10-15 GB livres em
# disco sao suficientes. Depois disso o cache do Docker reaproveita tudo.
#
# Se a imagem ja existir na maquina, use antes
# .devcontainer/imagem/devcontainer.json, que nao recompila nada.
###############################################################################
ARG UBUNTU_VERSION=24.04

# ---------------------------------------------------------------- builder ---
FROM ubuntu:${UBUNTU_VERSION} AS builder
SHELL ["/bin/bash", "-o", "pipefail", "-c"]
ENV DEBIAN_FRONTEND=noninteractive \
    LANG=C.UTF-8 \
    LC_ALL=C.UTF-8

COPY packages-build.txt /tmp/packages.txt
RUN apt-get update \
 && apt-get install -y --no-install-recommends $(grep -Ev '^[[:space:]]*(#|$)' /tmp/packages.txt | tr '\n' ' ') \
 && rm -f /tmp/packages.txt \
 && apt-get clean && rm -rf /var/lib/apt/lists/*

ARG ORFS_REPO=https://github.com/The-OpenROAD-Project/OpenROAD-flow-scripts.git
# Commit usado na VM da disciplina (ORFS 26Q4-174-gf52850725).
ARG ORFS_COMMIT=f52850725e4ffe4030175328aa976cd8fb4943b9
ENV ORFS_HOME=/opt/OpenROAD-flow-scripts

RUN git clone "${ORFS_REPO}" "${ORFS_HOME}" \
 && git -C "${ORFS_HOME}" checkout "${ORFS_COMMIT}" \
 && git -C "${ORFS_HOME}" submodule update --init --recursive --jobs "$(nproc)"

# Compila OpenROAD (Bazel), Yosys e kepler-formal em tools/install.
RUN cd "${ORFS_HOME}" && ./build_openroad.sh --local --threads "$(nproc)"

# O fluxo completo tem 1.1 GB (plataformas e designs de exemplo que nao sao
# usados pelo projeto). Ficam apenas o Makefile, os scripts e a plataforma
# Nangate45, apontada pelo config.mk da disciplina.
RUN cd "${ORFS_HOME}/flow" \
 && rm -rf designs tutorials docs test objects logs results reports \
 && find platforms -mindepth 1 -maxdepth 1 ! -name nangate45 ! -name common -exec rm -rf {} +

# ---------------------------------------------------------------- runtime ---
FROM ubuntu:${UBUNTU_VERSION} AS runtime
SHELL ["/bin/bash", "-o", "pipefail", "-c"]
ENV DEBIAN_FRONTEND=noninteractive \
    LANG=C.UTF-8 \
    LC_ALL=C.UTF-8

# Somente bibliotecas de runtime (levantadas com "ldd" dos binarios) e as
# ferramentas chamadas pelos comandos do guia. Sem compiladores nem -dev.
COPY packages-runtime.txt /tmp/packages.txt
RUN apt-get update \
 && apt-get install -y --no-install-recommends $(grep -Ev '^[[:space:]]*(#|$)' /tmp/packages.txt | tr '\n' ' ') \
 && rm -f /tmp/packages.txt \
 && apt-get clean && rm -rf /var/lib/apt/lists/*

# KLayout 0.30.12 (o pacote do Ubuntu e 0.28.16, antigo demais).
RUN cd /tmp \
 && curl -fsSLO --retry 3 --max-time 600 https://www.klayout.org/downloads/Ubuntu-24/klayout_0.30.12-1_amd64.deb \
 && echo "0181713e60891e461d6d1664c1b8e213  klayout_0.30.12-1_amd64.deb" | md5sum -c - \
 && apt-get install -y --no-install-recommends ./klayout_0.30.12-1_amd64.deb \
 && rm -f klayout_0.30.12-1_amd64.deb \
 && apt-get clean && rm -rf /var/lib/apt/lists/*

ARG UID=1000
ARG GID=1000
ARG USERNAME=asic

ENV ORFS_HOME=/opt/OpenROAD-flow-scripts \
    OPENROAD=/opt/OpenROAD-flow-scripts/tools/OpenROAD \
    FLOW_HOME=/opt/OpenROAD-flow-scripts/flow \
    QT_QPA_PLATFORM=offscreen \
    LD_LIBRARY_PATH=/opt/OpenROAD-flow-scripts/tools/install/kepler-formal/lib \
    PATH=/opt/OpenROAD-flow-scripts/tools/install/OpenROAD/bin:/opt/OpenROAD-flow-scripts/tools/install/yosys/bin:/opt/OpenROAD-flow-scripts/tools/install/kepler-formal/bin:$PATH

# Apenas binarios (282 MB) e arquivos do fluxo (12 MB) - nada do workspace.
COPY --chown=${UID}:${GID} --from=builder /opt/OpenROAD-flow-scripts/tools/install /opt/OpenROAD-flow-scripts/tools/install
COPY --chown=${UID}:${GID} --from=builder /opt/OpenROAD-flow-scripts/flow /opt/OpenROAD-flow-scripts/flow
COPY --chown=${UID}:${GID} --from=builder /opt/OpenROAD-flow-scripts/env.sh /opt/OpenROAD-flow-scripts/setup.sh /opt/OpenROAD-flow-scripts/

# A imagem base do Ubuntu ja tem o usuario "ubuntu" (UID 1000); substituimos
# por "asic" com o UID/GID do host.
RUN userdel -r ubuntu 2>/dev/null || true \
 && if ! getent group "${GID}" >/dev/null; then groupadd -g "${GID}" "${USERNAME}"; fi \
 && if ! getent passwd "${UID}" >/dev/null; then \
        useradd -m -u "${UID}" -g "${GID}" -s /bin/bash "${USERNAME}"; fi \
 && mkdir -p /work && chown "${UID}:${GID}" /work \
 && ln -sfn "${ORFS_HOME}" "/home/${USERNAME}/OpenROAD-flow-scripts"

USER ${UID}:${GID}
WORKDIR /work
CMD ["sleep", "infinity"]
