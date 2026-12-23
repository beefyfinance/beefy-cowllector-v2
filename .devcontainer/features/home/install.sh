#!/usr/bin/env bash
# Dev Containers feature: https://containers.dev/implementors/features/
# The home directory is a mount (docker-compose.yml), which hides the image's: its oh-my-zsh, .zshrc, .bashrc. So the
# image's is copied aside here, at build time, and seed-home (the onCreateCommand, on each container creation) copies
# into the mounted one whatever it lacks, never overwriting a file already there: a first start gets the image's home,
# a rebuild adds what's new and keeps what's yours. To take a newer .zshrc, delete yours and rebuild.
# Installs after common-utils, which writes the home directory (oh-my-zsh, .zshrc); this folder's features install
# outside it, or write it at creation (shell-aliases' postCreateCommand), so their order doesn't matter.
set -euo pipefail

USERNAME="${_REMOTE_USER:-node}"
HOME_DIR="${_REMOTE_USER_HOME:-/home/${USERNAME}}"
SKELETON="/usr/local/share/home-skeleton"

rm -rf "${SKELETON}"
install -d "${SKELETON}"
cp -a "${HOME_DIR}/." "${SKELETON}/"

cat >/usr/local/bin/seed-home <<EOF
#!/usr/bin/env bash
# The image's home directory files that \${HOME} lacks, from ${SKELETON} (the home feature); never overwrites one
set -euo pipefail
# --update=none on newer coreutils, where -n reports skipped files as a failure
if cp --help | grep -q -- '--update\[=UPDATE\]'; then
  cp -a --update=none "${SKELETON}/." "\${HOME}/"
else
  cp -an "${SKELETON}/." "\${HOME}/"
fi
EOF
chmod 0755 /usr/local/bin/seed-home

echo "home feature: ${HOME_DIR} copied to ${SKELETON}, seed-home installed"
