#!/bin/bash
set -euo pipefail
umask 077
[[ ${SSH_ORIGINAL_COMMAND:-} == release-152d190 ]] || exit 2
cd "$HOME/quantumops"
file=frontend/src/App.jsx
base=f43775b3870056ef0b80b486577c2eb36a9a6edde8f13c8473966384358c86be
next=6337b5781076fd0942c51c10f04e4eab097f804165f977e1bb7c30bf37417d70
exec 9>"$HOME/.frontend-release.lock"
flock -n 9
[[ -f $file && ! -L $file && -O $file ]]
check() { echo "$1  $2" | sha256sum -c - >/dev/null; }
check "$base" "$file"
git diff --quiet 3b22b496cdf818e987be5bc9fd7e016b38a34e9c -- frontend
[[ -z $(git ls-files --others --exclude-standard -- frontend/src) ]]
command -v chromium >/dev/null
backup=$(mktemp -d "$HOME/.release-XXXXXXXX")
cp -p "$file" "$backup/original"
check "$base" "$backup/original"
temp=$(mktemp frontend/src/.candidate-XXXXXXXX)
changed=0
render() {
  timeout 18 chromium --headless --disable-gpu --no-first-run --user-data-dir="$backup/browser" --virtual-time-budget=5000 --dump-dom https://bqlabs.in/quantum-ops/login >"$backup/dom" 2>/dev/null &&
  grep -q 'type="email"' "$backup/dom" && grep -q 'type="password"' "$backup/dom" &&
  grep -q 'Sign in securely' "$backup/dom"
}
health() {
  curl -fsS --max-time 6 https://bqlabs.in/quantum-ops/login -o "$backup/page" &&
  grep -q '/src/main.jsx' "$backup/page" &&
  curl -fsS --max-time 6 https://bqlabs.in/src/App.jsx -o "$backup/served" &&
  grep -q 'Quantum OPS' "$backup/served"
}
cleanup() {
  rc=$?
  trap - EXIT
  if ((changed)); then
    echo 'Release failed. Restoring previous file.'
    cp -p "$backup/original" "$temp" && mv -f "$temp" "$file" && check "$base" "$file" || { echo 'Manual recovery required'; exit 3; }
    sleep 3
    health && render && ! grep -q 'Could not confirm the change' "$backup/served" || echo 'Check restored site manually'
    rc=1
  fi
  rm -rf "$backup/browser"
  rm -f "$temp"
  exit "$rc"
}
trap cleanup EXIT
trap 'exit 1' HUP INT TERM
health && render || exit 1
! grep -q 'Could not confirm the change' "$backup/served" || exit 1
curl -fsS --max-time 25 https://raw.githubusercontent.com/bqlabsin-glitch/quantumops/152d190d78fcb78a11400d60706dda3da31f8493/frontend/src/App.jsx -o "$temp"
check "$next" "$temp"
chmod --reference="$file" "$temp"
check "$base" "$file"
changed=1
mv -f "$temp" "$file"
for attempt in 1 2 3 4; do
  sleep 3
  if health && grep -q 'Could not confirm the change' "$backup/served" && check "$next" "$file" && render; then
    changed=0
    echo 'Reviewed frontend served successfully'
    exit 0
  fi
done
exit 1
