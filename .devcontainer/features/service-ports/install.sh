#!/usr/bin/env bash
# Dev Containers feature: https://containers.dev/implementors/features/
# A repository's .env files and defaults point at localhost:<the port its own docker compose publishes>. Inside the
# container nothing listens there: the services are beside it (docker-compose.yml), or on the host. So service-ports
# (the postStartCommand, on each start) forwards each such port of the container's localhost, IPv4 and IPv6, to the
# service, with socat: the same .env works on the host and in here, and nothing overrides anyone's environment.
# At build time, as root: sudo is unavailable at runtime (no-new-privileges).
set -euo pipefail

PORTS="${PORTS:-}"

apt-get update
apt-get install -y --no-install-recommends socat
rm -rf /var/lib/apt/lists/*

cat >/usr/local/bin/service-ports <<SCRIPT
#!/usr/bin/env bash
# Forwards each <localhost port>=<host>:<port> of the service-ports feature's option (${PORTS}) from the container's
# localhost, in the background, as long as the container runs. The service-ports feature's postStartCommand; run it
# again any time: a port already forwarded is left alone
set -euo pipefail
IFS=',' read -ra pairs <<< "${PORTS}"
for pair in "\${pairs[@]}"; do
  [[ -n "\${pair}" ]] || continue
  port="\${pair%%=*}"
  target="\${pair#*=}"
  if (exec 3<>"/dev/tcp/127.0.0.1/\${port}") 2>/dev/null; then
    echo "service-ports: localhost:\${port} already forwarded"
    continue
  fi
  # setsid nohup: outlives the lifecycle command that starts it; socat resolves the target on each connection, so a
  # service that isn't up yet (or restarts) is reached once it is
  setsid nohup socat "TCP4-LISTEN:\${port},bind=127.0.0.1,fork,reuseaddr" "TCP:\${target}" >/dev/null 2>&1 </dev/null &
  setsid nohup socat "TCP6-LISTEN:\${port},bind=[::1],ipv6only=1,fork,reuseaddr" "TCP:\${target}" >/dev/null 2>&1 </dev/null &
  echo "service-ports: localhost:\${port} -> \${target}"
done
SCRIPT
chmod 0755 /usr/local/bin/service-ports

echo "service-ports feature: socat installed, service-ports forwards ${PORTS:-nothing}"
