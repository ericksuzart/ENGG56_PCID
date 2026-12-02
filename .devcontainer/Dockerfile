# syntax=docker/dockerfile:1.7@sha256:a57df69d0ea827fb7266491f2813635de6f17269be881f696fbfdf2d83dda33e
# Imagem de desenvolvimento do fluxo ASIC (ENGG56).
#
# Estagios: builder-base - Ubuntu + o snapshot do apt + os pacotes de
#   compilacao. builder      - compila OpenROAD, Yosys e kepler-formal. Nao vai
#   para a imagem final. runtime-base - Ubuntu + o snapshot do apt + as
#                  bibliotecas de runtime. runtime      - binarios e arquivos do
#   pipeline usados pelos comandos do workflow. ~1.6 GB. dev          - camada
#   fina sobre a imagem do estagio "runtime" com o usuario do host e o zsh do
#                  prompt.
#
# Custo do build: a primeira construcao compila tudo do zero (OpenROAD e Qt via
# Bazel, Yosys e kepler-formal via CMake) e leva de ~30 min a algumas horas,
# dependendo de CPU e RAM ~10-15 GB livres em disco são suficientes. Depois
# disso o cache do Docker reaproveita apenas o necessário.

ARG UBUNTU_VERSION=24.04
ARG UBUNTU_DIGEST=sha256:261d8cb462e9e7dba34577fd5e443220b1d9cc650157958bbab4523a5c5124e2
ARG APT_SNAPSHOT=20261201T000000Z
ARG DEV_BASE_IMAGE=asic-flow:24.04

# ---------------------------------------------------------------- builder ---
# Ubuntu + snapshot do apt fixos + pacotes de compilacao.
FROM ubuntu:${UBUNTU_VERSION}@${UBUNTU_DIGEST} AS builder-base
SHELL ["/bin/bash", "-o", "pipefail", "-c"]
ENV DEBIAN_FRONTEND=noninteractive \
    LANG=C.UTF-8 \
    LC_ALL=C.UTF-8

ARG APT_SNAPSHOT

RUN rm -f /etc/apt/sources.list.d/ubuntu.sources \
 && printf '%s\n' \
      'Types: deb' \
      "URIs: https://snapshot.ubuntu.com/ubuntu/${APT_SNAPSHOT}" \
      'Suites: noble noble-updates noble-security' \
      'Components: main restricted universe multiverse' \
      'Signed-By: /usr/share/keyrings/ubuntu-archive-keyring.gpg' \
      > /etc/apt/sources.list.d/snapshot.sources \
 && apt-get update \
      -o Acquire::https::Verify-Peer=false \
      -o Acquire::https::Verify-Host=false \
 && apt-get install -y --no-install-recommends \
      -o Acquire::https::Verify-Peer=false \
      -o Acquire::https::Verify-Host=false \
      ca-certificates \
 && apt-get clean && rm -rf /var/lib/apt/lists/*

# Pacotes com nome=versao
COPY packages-build.txt /tmp/packages.txt
RUN apt-get update \
 && apt-get install -y --no-install-recommends $(grep -Ev '^[[:space:]]*(#|$)' /tmp/packages.txt | tr '\n' ' ') \
 && rm -f /tmp/packages.txt \
 && apt-get clean && rm -rf /var/lib/apt/lists/*

FROM builder-base AS builder

ARG ORFS_REPO=https://github.com/The-OpenROAD-Project/OpenROAD-flow-scripts.git
# Commit usado na VM da disciplina (ORFS 26Q4-174-gf52850725).
ARG ORFS_COMMIT=f52850725e4ffe4030175328aa976cd8fb4943b9
ENV ORFS_HOME=/opt/OpenROAD-flow-scripts

RUN git clone "${ORFS_REPO}" "${ORFS_HOME}" \
 && git -C "${ORFS_HOME}" checkout "${ORFS_COMMIT}" \
 && git -C "${ORFS_HOME}" submodule update --init --recursive --jobs "$(nproc)"

# instala o bazelisk 1.28.1 com checksum + as bibliotecas xcb que o binario que
# o GUI precisa.
RUN "${ORFS_HOME}/tools/OpenROAD/etc/DependencyInstaller.sh" -bazel

RUN printf '%s\n' \
      '' \
      '# GitHub archives: BCR Cloudflare mirror first, GitHub as fallback.' \
      'rewrite github\.com/(.*) bcr.cloudflaremirrors.com/github.com/$1' \
      'rewrite github\.com/(.*) github.com/$1' \
    >> "${ORFS_HOME}/tools/OpenROAD/bazel/downloader.cfg"

# Compila OpenROAD (Bazel), Yosys e kepler-formal em tools/install.
# O cache do Bazel fica em um volume de build (--mount=type=cache): nao entra
# na imagem e sobrevive a uma tentativa interrompida, que assim continua de
# onde parou em vez de recompilar tudo.
RUN --mount=type=cache,target=/root/.cache,sharing=locked \
    cd "${ORFS_HOME}" && ./build_openroad.sh --local --threads "$(nproc)"

# O fluxo completo tem 1.1 GB (plataformas e designs de exemplo que nao sao
# usados pelo projeto). Ficam apenas o Makefile, os scripts e a plataforma
# Nangate45, apontada pelo config.mk da disciplina.
RUN cd "${ORFS_HOME}/flow" \
 && rm -rf designs tutorials docs test objects logs results reports \
 && find platforms -mindepth 1 -maxdepth 1 ! -name nangate45 ! -name common -exec rm -rf {} +

# ----------------------------------------------------------- runtime-base ---
# Ubuntu + snapshot do apt congelado + somente bibliotecas de runtime.
FROM ubuntu:${UBUNTU_VERSION}@${UBUNTU_DIGEST} AS runtime-base
SHELL ["/bin/bash", "-o", "pipefail", "-c"]
ENV DEBIAN_FRONTEND=noninteractive \
    LANG=C.UTF-8 \
    LC_ALL=C.UTF-8

ARG APT_SNAPSHOT

# Mesmo bloco do builder-base, e pelo mesmo motivo.
RUN rm -f /etc/apt/sources.list.d/ubuntu.sources \
 && printf '%s\n' \
      'Types: deb' \
      "URIs: https://snapshot.ubuntu.com/ubuntu/${APT_SNAPSHOT}" \
      'Suites: noble noble-updates noble-security' \
      'Components: main restricted universe multiverse' \
      'Signed-By: /usr/share/keyrings/ubuntu-archive-keyring.gpg' \
      > /etc/apt/sources.list.d/snapshot.sources \
 && apt-get update \
      -o Acquire::https::Verify-Peer=false \
      -o Acquire::https::Verify-Host=false \
 && apt-get install -y --no-install-recommends \
      -o Acquire::https::Verify-Peer=false \
      -o Acquire::https::Verify-Host=false \
      ca-certificates \
 && apt-get clean && rm -rf /var/lib/apt/lists/*

# Somente bibliotecas de runtime (levantadas com "ldd" dos binarios) e as
# ferramentas chamadas pelos comandos do guia. Sem compiladores nem -dev.
COPY packages-runtime.txt /tmp/packages.txt
RUN apt-get update \
 && apt-get install -y --no-install-recommends $(grep -Ev '^[[:space:]]*(#|$)' /tmp/packages.txt | tr '\n' ' ') \
 && rm -f /tmp/packages.txt \
 && apt-get clean && rm -rf /var/lib/apt/lists/*

# ---------------------------------------------------------------- runtime ---
FROM runtime-base AS runtime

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

# Apenas binarios (282 MB) e arquivos do fluxo (12 MB)
COPY --chown=${UID}:${GID} --from=builder /opt/OpenROAD-flow-scripts/tools/install /opt/OpenROAD-flow-scripts/tools/install
COPY --chown=${UID}:${GID} --from=builder /opt/OpenROAD-flow-scripts/flow /opt/OpenROAD-flow-scripts/flow
COPY --chown=${UID}:${GID} --from=builder /opt/OpenROAD-flow-scripts/env.sh /opt/OpenROAD-flow-scripts/setup.sh /opt/OpenROAD-flow-scripts/

# A imagem base do Ubuntu ja tem o usuario "ubuntu" (UID 1000);
RUN userdel -r ubuntu 2>/dev/null || true \
 && if ! getent group "${GID}" >/dev/null; then groupadd -g "${GID}" "${USERNAME}"; fi \
 && if ! getent passwd "${UID}" >/dev/null; then \
        useradd -m -u "${UID}" -g "${GID}" -s /bin/bash "${USERNAME}"; fi \
 && mkdir -p /work && chown "${UID}:${GID}" /work \
 && ln -sfn "${ORFS_HOME}" "/home/${USERNAME}/OpenROAD-flow-scripts"

USER ${UID}:${GID}
WORKDIR /work
CMD ["sleep", "infinity"]

# ------------------------------------------------------------------ dev ---

FROM ${DEV_BASE_IMAGE} AS dev

USER root
SHELL ["/bin/bash", "-o", "pipefail", "-c"]

# Mesmo snapshot do apt das etapas acima (ARG global APT_SNAPSHOT): e o que
# mantem as versoes fixas. Se um mudar, o outro muda junto.
ARG APT_SNAPSHOT

# zsh + zsh-common, que a imagem do toolchain nao traz. A versao vem do
# snapshot, entao nao depende do archive de hoje.
RUN rm -f /etc/apt/sources.list.d/ubuntu.sources \
 && printf '%s\n' \
      'Types: deb' \
      "URIs: https://snapshot.ubuntu.com/ubuntu/${APT_SNAPSHOT}" \
      'Suites: noble noble-updates noble-security' \
      'Components: main restricted universe multiverse' \
      'Signed-By: /usr/share/keyrings/ubuntu-archive-keyring.gpg' \
      > /etc/apt/sources.list.d/snapshot.sources \
 && apt-get update \
 && apt-get install -y --no-install-recommends \
      zsh=5.9-6ubuntu2 \
      zsh-common=5.9-6ubuntu2 \
 && apt-get clean && rm -rf /var/lib/apt/lists/*

# O prompt vai para o /etc/skel: o useradd -m logo abaixo copia para o home.
COPY zshrc /etc/skel/.zshrc

# Troca o usuario fixo da imagem do toolchain (o de UID/GID 1000, hoje "asic")
# pelo usuario do host. O dev container ajusta aos do host na primeira abertura
# (updateRemoteUserUID).
ARG USERNAME=vscode
ARG UID=1000
ARG GID=1000
RUN set -eux; \
    old_user="$(getent passwd "${UID}" | cut -d: -f1 || true)"; \
    if [ -n "$old_user" ]; then userdel -r "$old_user" 2>/dev/null || userdel "$old_user"; fi; \
    old_group="$(getent group "${GID}" | cut -d: -f1 || true)"; \
    if [ -n "$old_group" ]; then groupdel "$old_group" 2>/dev/null || true; fi; \
    groupadd --gid "${GID}" "${USERNAME}"; \
    useradd --uid "${UID}" --gid "${GID}" --create-home --shell /bin/zsh "${USERNAME}"; \
    ln -sfn /opt/OpenROAD-flow-scripts "/home/${USERNAME}/OpenROAD-flow-scripts"

ENV SHELL=/bin/zsh
USER ${USERNAME}
WORKDIR /home/${USERNAME}
CMD ["sleep", "infinity"]
