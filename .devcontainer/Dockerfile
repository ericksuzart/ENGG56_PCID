# syntax=docker/dockerfile:1.7
###############################################################################
# Imagem de desenvolvimento do fluxo ASIC da disciplina ENGG56.
#
# Base: Ubuntu 24.04
# Conteudo: OpenROAD Flow Scripts (commit fixado) + OpenROAD + Yosys +
#           kepler-formal + KLayout 0.30.12 + Icarus Verilog + GTKWave +
#           Graphviz/xdot.
#
# O dev container usa este arquivo (ver devcontainer.json).
# ATENCAO: o estagio "builder" compila OpenROAD (Bazel), Yosys e
# kepler-formal. Reserve ~30 GB livres e 30-90 min na primeira construcao.
# A imagem final fica em ~3 GB; fontes e cache do Bazel ficam no builder.
#
# Se a imagem ja existir na maquina (ex.: construida a partir da VM),
# use a configuracao .devcontainer/imagem/devcontainer.json em vez desta.
###############################################################################
ARG UBUNTU_VERSION=24.04

# --------------------------------------------------------------- toolchain ---
FROM ubuntu:${UBUNTU_VERSION} AS toolchain
SHELL ["/bin/bash", "-o", "pipefail", "-c"]
ENV DEBIAN_FRONTEND=noninteractive \
    LANG=C.UTF-8 \
    LC_ALL=C.UTF-8

COPY packages.txt /tmp/packages.txt
RUN apt-get update \
 && apt-get install -y --no-install-recommends $(grep -Ev '^[[:space:]]*(#|$)' /tmp/packages.txt | tr '\n' ' ') \
 && rm -f /tmp/packages.txt \
 && apt-get clean && rm -rf /var/lib/apt/lists/*

# KLayout 0.30.12: mesma versao que o ORFS instala (o pacote do Ubuntu e 0.28).
RUN cd /tmp \
 && curl -fsSLO https://www.klayout.org/downloads/Ubuntu-24/klayout_0.30.12-1_amd64.deb \
 && echo "0181713e60891e461d6d1664c1b8e213  klayout_0.30.12-1_amd64.deb" | md5sum -c - \
 && apt-get install -y --no-install-recommends ./klayout_0.30.12-1_amd64.deb \
 && rm -f klayout_0.30.12-1_amd64.deb \
 && apt-get clean && rm -rf /var/lib/apt/lists/*

# ----------------------------------------------------------------- builder ---
FROM toolchain AS builder
ARG ORFS_REPO=https://github.com/The-OpenROAD-Project/OpenROAD-flow-scripts.git
# Commit usado na VM da disciplina (ORFS 26Q4-174-gf52850725).
ARG ORFS_COMMIT=f52850725e4ffe4030175328aa976cd8fb4943b9
ENV ORFS_HOME=/opt/OpenROAD-flow-scripts

RUN git clone "${ORFS_REPO}" "${ORFS_HOME}" \
 && git -C "${ORFS_HOME}" checkout "${ORFS_COMMIT}" \
 && git -C "${ORFS_HOME}" submodule update --init --recursive --jobs "$(nproc)"

# Compila OpenROAD (Bazel), Yosys e kepler-formal em tools/install.
RUN cd "${ORFS_HOME}" && ./build_openroad.sh --local --threads "$(nproc)"

# ------------------------------------------------------------------- final ---
FROM toolchain AS final
ARG UID=1000
ARG GID=1000
ARG USERNAME=asic

ENV ORFS_HOME=/opt/OpenROAD-flow-scripts \
    OPENROAD=/opt/OpenROAD-flow-scripts/tools/OpenROAD \
    FLOW_HOME=/opt/OpenROAD-flow-scripts/flow \
    QT_QPA_PLATFORM=offscreen \
    LD_LIBRARY_PATH=/opt/OpenROAD-flow-scripts/tools/install/kepler-formal/lib \
    PATH=/opt/OpenROAD-flow-scripts/tools/install/OpenROAD/bin:/opt/OpenROAD-flow-scripts/tools/install/yosys/bin:/opt/OpenROAD-flow-scripts/tools/install/kepler-formal/bin:$PATH

COPY --chown=${UID}:${GID} --from=builder /opt/OpenROAD-flow-scripts/tools/install /opt/OpenROAD-flow-scripts/tools/install
COPY --chown=${UID}:${GID} --from=builder /opt/OpenROAD-flow-scripts/flow /opt/OpenROAD-flow-scripts/flow
COPY --chown=${UID}:${GID} --from=builder /opt/OpenROAD-flow-scripts/env.sh /opt/OpenROAD-flow-scripts/setup.sh /opt/OpenROAD-flow-scripts/

# A imagem base do Ubuntu ja tem o usuario "ubuntu" com UID 1000; removemos
# para manter o mesmo usuario "asic" (UID/GID do host) da imagem de referencia.
RUN userdel -r ubuntu 2>/dev/null || true \
 && if ! getent group "${GID}" >/dev/null; then groupadd -g "${GID}" "${USERNAME}"; fi \
 && if ! getent passwd "${UID}" >/dev/null; then \
        useradd -m -u "${UID}" -g "${GID}" -s /bin/bash "${USERNAME}"; fi \
 && mkdir -p /work && chown "${UID}:${GID}" /work \
 && ln -sfn "${ORFS_HOME}" "/home/${USERNAME}/OpenROAD-flow-scripts"

USER ${UID}:${GID}
WORKDIR /work
CMD ["sleep", "infinity"]
