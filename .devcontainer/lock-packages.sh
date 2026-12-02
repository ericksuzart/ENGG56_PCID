#!/usr/bin/env bash
# Regenera packages-build.txt e packages-runtime.txt com as versoes exatas que o
# snapshot do apt.
#
#   bash .devcontainer/lock-packages.sh [timestamp]
#
set -euo pipefail

HERE=$(cd "$(dirname "$0")" && pwd)
DOCKERFILE="$HERE/Dockerfile"

read_arg() { sed -n "s/^ARG $1=//p" "$DOCKERFILE" | head -1; }

UBUNTU_VERSION=$(read_arg UBUNTU_VERSION)
DIGEST=$(read_arg UBUNTU_DIGEST)
if [ $# -gt 0 ]; then
    TS=$1
else
    TS=$(read_arg APT_SNAPSHOT)
fi

if [ -z "$UBUNTU_VERSION" ] || [ -z "$DIGEST" ]; then
    echo "erro: ARG UBUNTU_VERSION / UBUNTU_DIGEST nao encontrados em $DOCKERFILE" >&2
    exit 1
fi
if [ -z "$TS" ]; then
    echo "erro: informe o timestamp do snapshot ou defina APT_SNAPSHOT no Dockerfile" >&2
    exit 1
fi

IMG="ubuntu:$UBUNTU_VERSION@$DIGEST"
echo "imagem:   $IMG"
echo "snapshot: $TS"

RESOLVED=$(docker run --rm -i -e TS="$TS" -v "$HERE:/cfg:ro" "$IMG" bash -s <<'INNER'
set -uo pipefail
export DEBIAN_FRONTEND=noninteractive
OPTS="--option Acquire::https::Verify-Peer=false --option Acquire::https::Verify-Host=false"

rm -f /etc/apt/sources.list.d/ubuntu.sources
printf '%s\n' \
  'Types: deb' \
  "URIs: https://snapshot.ubuntu.com/ubuntu/$TS" \
  'Suites: noble noble-updates noble-security' \
  'Components: main restricted universe multiverse' \
  'Signed-By: /usr/share/keyrings/ubuntu-archive-keyring.gpg' \
  > /etc/apt/sources.list.d/snapshot.sources

apt-get update $OPTS >/dev/null
apt-get install -y --no-install-recommends $OPTS ca-certificates >/dev/null
apt-get update >/dev/null

for stage in build runtime; do
    for p in $(grep -Ev '^[[:space:]]*(#|$)' "/cfg/packages-$stage.txt" | sed 's/=.*//'); do
        v=$(apt-cache policy "$p" 2>/dev/null | awk '/Candidate:/{print $2}')
        if [ -z "$v" ] || [ "$v" = "(none)" ]; then
            # Pacote virtual: nao tem versao propria, quem o fornece e outro
            # pacote. Fica sem pin e o apt resolve durante o build.
            echo "aviso: $p ($stage) e pacote virtual, fica sem versao" >&2
            echo "RES $stage $p"
        else
            echo "RES $stage $p=$v"
        fi
    done
done
INNER
)

for stage in build runtime; do
    BODY=$(printf '%s\n' "$RESOLVED" | awk -v s="$stage" '$1=="RES" && $2==s {print $3}')
    COUNT=$(printf '%s\n' "$BODY" | grep -c . || true)
    FILE="$HERE/packages-$stage.txt"
    HEADER=$(awk 'BEGIN{h=1} h && /^#/ {print; next} {h=0}' "$FILE")

    printf '%s\n\n%s\n' "$HEADER" "$BODY" > "$FILE.tmp"
    mv "$FILE.tmp" "$FILE"
    echo "packages-$stage.txt: $COUNT entradas"
done
