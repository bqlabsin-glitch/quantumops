# Source from a dedicated Bash step. Only the private agent survives until step exit.
set -euo pipefail
umask 077
: "${KEY:?missing encrypted key}" "${PASSPHRASE:?missing key passphrase}"
export -n KEY PASSPHRASE
dir=$(mktemp -d)
unset SSH_AGENT_PID SSH_AUTH_SOCK
cleanup_agent() {
  if [[ -n ${SSH_AGENT_PID:-} ]]; then ssh-agent -k >/dev/null || true; fi
  rm -rf "$dir"
}
trap cleanup_agent EXIT
eval "$(ssh-agent -s -t 120)" >/dev/null
printf '%s\n' '#!/bin/sh' 'printf "%s\n" "$PASSPHRASE"' > "$dir/askpass"
chmod 700 "$dir/askpass"
printf '%s\n' "$KEY" | tr -d '\r' > "$dir/key"
unset KEY
SSH_ASKPASS="$dir/askpass" SSH_ASKPASS_REQUIRE=force PASSPHRASE="$PASSPHRASE" \
  ssh-add -t 120 "$dir/key" </dev/null 2>/dev/null || {
    echo "Cannot unlock the deployment key" >&2
    exit 1
  }
unset PASSPHRASE
rm -f "$dir/key" "$dir/askpass"
ssh-add -L > "$dir/key.pub"
