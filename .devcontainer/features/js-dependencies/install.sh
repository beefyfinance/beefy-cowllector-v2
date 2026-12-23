#!/usr/bin/env bash
# Dev Containers feature: https://containers.dev/implementors/features/
# What devcontainer-feature.json declares:
#   mounts             two volumes, kept across restarts and rebuilds, named plainly (no ${devcontainerId}): Compose
#                      prefixes them with its project's name (<project>_node-modules, <project>_cache), which keeps each
#                      project's apart. Outside Compose they would be shared by every project's container:
#                      /workspace/node_modules  apart from the host's (native binaries differ). At /workspace, the
#                                               container's workspace folder (docker-compose.yml): a feature's mounts
#                                               can't read it
#                      /cache                   every tool's cache, safe to delete (the tools refill it)
#   postCreateCommand  install-dependencies (below), in the workspace folder, as devcontainer.json's own run
#   containerEnv       where each tool caches in /cache:
#     XDG_CACHE_HOME                   yarn classic, pnpm's metadata, corepack's releases, node-gyp's headers, any tool
#                                      following XDG
#     npm_config_cache                 npm, which doesn't
#     pnpm_config_store_dir            pnpm's store, set rather than left to its default: unset, pnpm puts a store at
#                                      the root of node_modules' filesystem (its volume) when its default is on another
#     YARN_GLOBAL_FOLDER               yarn berry's global folder, which holds its cache
#     BUN_INSTALL_CACHE_DIR            bun, whose BUN_INSTALL (../bun) would otherwise put it under /usr/local/bun
#     COREPACK_ENABLE_DOWNLOAD_PROMPT  corepack (a pinned yarn) fetches the project's release unasked
set -euo pipefail

USERNAME="${_REMOTE_USER:-node}"
GROUP="$(id -gn "${USERNAME}")"
FEATURE_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# The volumes' mount points, writable by any user (1777, as /tmp): Docker gives a new volume the owner and mode of the
# image's directory at its mount point, even under the workspace's bind mount (root's, were there none). An owner
# alone isn't enough: updateRemoteUserUID later gives the remote user the host's UID and chowns only its home
# directory, and nothing can chown at runtime (no sudo, no-new-privileges, cap_drop ALL)
install -d -m 1777 -o "${USERNAME}" -g "${GROUP}" /workspace/node_modules /cache

install -m 0755 "${FEATURE_DIR}/install-dependencies.sh" /usr/local/bin/install-dependencies

echo "js-dependencies feature: /workspace/node_modules and /cache writable by any user, install-dependencies installed"
