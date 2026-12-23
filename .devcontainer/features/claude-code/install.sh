#!/usr/bin/env bash
# Dev Containers feature: https://containers.dev/implementors/features/
# devcontainer-feature.json also adds the VS Code extension, pinned to this CLI's release, and DISABLE_AUTOUPDATER: the
# CLI updates only with a rebuild, in step with the extension. Its state (login, MCP servers, conversations: ~/.claude,
# ~/.claude.json) lives in the home directory, which docker-compose.yml keeps across rebuilds.
set -euo pipefail

VERSION="${VERSION:-2.1.354}"

# node and npm from the node feature (installsAfter), on PATH through its containerEnv. Into its global prefix, as the
# upstream feature does; the package's postinstall links its platform binary
if ! command -v npm >/dev/null 2>&1; then
  echo "claude-code feature: npm not found; add ghcr.io/devcontainers/features/node before this feature" >&2
  exit 1
fi
npm install --global --no-fund --no-audit "@anthropic-ai/claude-code@${VERSION}" </dev/null

if ! installed="$(timeout 30 claude --version </dev/null)"; then
  echo "claude-code feature: install failed — claude doesn't run" >&2
  exit 1
fi

echo "${installed} installed at $(command -v claude)"
