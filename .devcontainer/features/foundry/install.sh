#!/usr/bin/env bash
# Dev Containers feature: https://containers.dev/implementors/features/
# Into /usr/local/foundry (FOUNDRY_DIR), not foundryup's default ~/.foundry: the home directory is a volume kept across
# rebuilds (docker-compose.yml), which would hide a rebuild's newer Foundry behind the first one's. Its bin/ is on PATH
# (containerEnv). The global config stays ~/.foundry/foundry.toml.
set -euo pipefail

# devcontainer option `foundryVersion` -> env var FOUNDRYVERSION
FOUNDRYVERSION="${FOUNDRYVERSION:-stable}"
export FOUNDRY_DIR="/usr/local/foundry"

apt-get update
apt-get install -y --no-install-recommends curl ca-certificates git jq
rm -rf /var/lib/apt/lists/*

# install v2.0.0: https://github.com/foundry-rs/foundryup/releases/tag/v2.0.0. FOUNDRYUP_VERSION pins the foundryup
# binary the script downloads to the same release, which is otherwise the latest
curl -fsSL https://raw.githubusercontent.com/foundry-rs/foundryup/ca054977e417755ce653fb1420832d41b518753e/foundryup-init.sh | FOUNDRYUP_VERSION=2.0.0 bash
"${FOUNDRY_DIR}/bin/foundryup" --install "${FOUNDRYVERSION}"
chmod -R a+rX "${FOUNDRY_DIR}"

for bin in forge cast anvil chisel; do
  if [[ ! -x "${FOUNDRY_DIR}/bin/${bin}" ]]; then
    echo "foundry feature: install failed — ${FOUNDRY_DIR}/bin/${bin} missing" >&2
    exit 1
  fi
done

echo "foundry $("${FOUNDRY_DIR}/bin/forge" --version | head -1) installed in ${FOUNDRY_DIR}/bin"
