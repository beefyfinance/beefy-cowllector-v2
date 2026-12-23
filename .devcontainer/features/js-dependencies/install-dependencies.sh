#!/usr/bin/env bash
# Installs the dependencies of the workspace (the directory given, else the current one) from its lockfile, frozen,
# with its own package manager: package.json's packageManager, else its lockfile's (pnpm, npm, yarn classic or berry,
# bun). Their downloads are cached in /cache, so a rebuild installs from there rather than the network.
# The js-dependencies feature's postCreateCommand; run it again any time.
set -euo pipefail

cd "${1:-.}"

log() {
  echo "install-dependencies: $*" >&2
}

if [[ ! -f package.json ]]; then
  log "no package.json, nothing to install"
  exit 0
fi

# package.json's packageManager (`yarn@4.5.0+sha512…`), else empty
FIELD="$(node -e 'process.stdout.write(require("./package.json").packageManager ?? "")')"
if [[ -n "${FIELD}" ]]; then
  PM="${FIELD%%@*}"
elif [[ -f pnpm-lock.yaml ]]; then
  PM=pnpm
elif [[ -f yarn.lock ]]; then
  PM=yarn
elif [[ -f bun.lock || -f bun.lockb ]]; then
  PM=bun
else
  PM=npm
fi

# The base image's yarn is classic (1.x). A project pinning yarn (packageManager) gets corepack's shim instead, ahead
# of it on PATH (node's bin directory, the node feature's, writable by the remote user), which runs the pinned release
if [[ "${FIELD}" == yarn@* ]] && command -v corepack >/dev/null 2>&1; then
  corepack enable --install-directory "$(dirname "$(command -v node)")" yarn
fi

# many packages' watchers and builds open more files than the default limit
ulimit -n 65536 || true

log "installing $(pwd)'s with ${PM}"
# Frozen when there is a lockfile: the install matches it or fails, never rewrites it
case "${PM}" in
  pnpm)
    if [[ -f pnpm-lock.yaml ]]; then pnpm install --frozen-lockfile; else pnpm install; fi
    ;;
  npm)
    # npm ci empties node_modules rather than removing it, so it works on the node_modules volume
    if [[ -f package-lock.json || -f npm-shrinkwrap.json ]]; then npm ci; else npm install; fi
    ;;
  yarn)
    if [[ ! -f yarn.lock ]]; then
      yarn install
    elif [[ "$(yarn --version)" == 1.* ]]; then
      yarn install --frozen-lockfile
    else
      yarn install --immutable
    fi
    ;;
  bun)
    if [[ -f bun.lock || -f bun.lockb ]]; then bun install --frozen-lockfile; else bun install; fi
    ;;
  *)
    log "unsupported package manager: ${PM}"
    exit 1
    ;;
esac
