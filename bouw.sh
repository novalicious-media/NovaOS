#!/usr/bin/env bash
# Bouwt NovaOS op elke Linux-pc met Docker of Podman. De ISO komt in de map uit/.
set -euo pipefail
cd "$(dirname "$0")"; mkdir -p uit
D=$(command -v docker || command -v podman) || { echo "Installeer eerst Docker of Podman."; exit 1; }
exec "$D" run --rm --privileged -e NOVA_UPSTREAM -v "$PWD:/src:ro" -v "$PWD/uit:/uit" docker.io/library/archlinux:base-devel bash /src/ci/build-inside.sh /src /uit
