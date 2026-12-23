#!/usr/bin/env bash
# Dev Containers feature: https://containers.dev/implementors/features/
set -euo pipefail

ALIASES="${ALIASES:-p=pnpm}"
alias_defs=()

trim() {
  local value="$1"
  value="${value#"${value%%[![:space:]]*}"}"
  value="${value%"${value##*[![:space:]]}"}"
  printf '%s' "${value}"
}

IFS=',' read -r -a raw_aliases <<< "${ALIASES}"
for alias_def in "${raw_aliases[@]}"; do
  alias_def="$(trim "${alias_def}")"
  [ -z "${alias_def}" ] && continue
  alias_defs+=("${alias_def}")
done

# The aliases in the image, sourced by a line in the shells' rc files. That line is added when the container is
# created (shell-aliases-hook, the postCreateCommand), not here: the home directory is a mount (docker-compose.yml),
# which hides what a build writes there. Aliases changed in devcontainer.json take with a rebuild, the line the same
ALIASES_FILE="/usr/local/share/shell-aliases/aliases.sh"
install -d "$(dirname "${ALIASES_FILE}")"
: >"${ALIASES_FILE}"
if [ "${#alias_defs[@]}" -gt 0 ]; then
  printf 'alias %s\n' "${alias_defs[@]}" >"${ALIASES_FILE}"
fi
chmod a+r "${ALIASES_FILE}"

cat >/usr/local/bin/shell-aliases-hook <<HOOK
#!/usr/bin/env bash
# Sources ${ALIASES_FILE} from \${HOME}'s .bashrc and .zshrc (the shell-aliases feature's postCreateCommand)
set -euo pipefail
line="[ -f ${ALIASES_FILE} ] && . ${ALIASES_FILE}"
for rc in "\${HOME}/.bashrc" "\${HOME}/.zshrc"; do
  grep -qxF "\${line}" "\${rc}" 2>/dev/null && continue
  # on a line of its own, were the file's last one unterminated
  if [ -s "\${rc}" ] && [ -n "\$(tail -c1 "\${rc}")" ]; then echo >>"\${rc}"; fi
  echo "\${line}" >>"\${rc}"
done
HOOK
chmod 0755 /usr/local/bin/shell-aliases-hook

echo "shell-aliases feature: configured ${#alias_defs[@]} alias(es) in ${ALIASES_FILE}"
