#!/bin/bash
set -euo pipefail
umask 022
[[ ${SSH_ORIGINAL_COMMAND:-} == release-152d190 ]] || exit 2
live=/var/www/bqlabs/live
old=/var/www/bqlabs/releases/recovery-20261213-3b22b49
origin=https://bqlabs.in
cd "$live"
exec 9>.deploy.lock
flock -n 9
[[ $(readlink -f current) == "$old" && -L current ]]
work=$(mktemp -d .check.XXXXXXXX)
new=$(mktemp -d "$live/152d190.XXXXXXXX")
changed=0
switch_release() {
  ln -s "$1" "$work/link" && mv -Tf "$work/link" current
}
probe() {
  curl -fsS --max-time 6 "$origin/$1" -o "$work/served" &&
    cmp -s "$work/served" "$2"
}
verify_previous() {
  probe quantum-ops/login "$old/index.html" &&
    probe assets/index-eciBc2G9.js "$old/assets/index-eciBc2G9.js" &&
    probe assets/index-B-QySnWs.css "$old/assets/index-B-QySnWs.css"
}
restore() {
  rc=$?
  trap - EXIT
  if ((changed)); then
    switch_release "$old" && verify_previous &&
      echo 'Previous release restored' || echo 'Manual rollback verification required' >&2
    rc=1
  fi
  rm -rf "$work"
  if ((rc)) && [[ $(readlink -f current) == "$old" ]]; then rm -rf "$new"; fi
  exit "$rc"
}
trap restore EXIT
trap 'exit 1' HUP INT TERM
grep -q '/assets/index-eciBc2G9.js' "$old/index.html"
grep -q '/assets/index-B-QySnWs.css' "$old/index.html"
verify_previous
# Accept only the three reviewed files in fixed order, with no archive paths.
timeout 40 python3 -c '
import hashlib, pathlib, sys
root = pathlib.Path(sys.argv[1])
for name, size, digest in [
    ("index.html", 662, "d7de286675d29b72d42e63f4e0311830dc7ec12b6bc1496d48fab775b93bb9e3"),
    ("assets/index-3xBmTUZb.js", 175706, "88a1a54c7ca47974b9c15d07b3c3cc9b2e4a811caac6aa073569c616727a7a34"),
    ("assets/index-B-QySnWs.css", 17579, "3182a2b97a6426fef6b8469a80b38d25ad8c89dcb8ae1e9e1acacd0769c6031b"),
]:
    data = sys.stdin.buffer.read(size)
    if hashlib.sha256(data).hexdigest() != digest:
        sys.exit("Unexpected release bytes")
    target = root / name
    target.parent.mkdir(exist_ok=True)
    target.write_bytes(data)
if sys.stdin.buffer.read(1):
    sys.exit("Extra release bytes")
' "$new"
# Keep the previous script available for browsers with old HTML.
cp "$old/assets/index-eciBc2G9.js" "$new/assets/"
if [[ -f "$old/favicon.svg" ]]; then cp "$old/favicon.svg" "$new/"; fi
chmod 755 "$new"
[[ $(readlink -f current) == "$old" ]]
changed=1
switch_release "$new"
probe quantum-ops/login "$new/index.html"
probe assets/index-3xBmTUZb.js "$new/assets/index-3xBmTUZb.js"
probe assets/index-B-QySnWs.css "$new/assets/index-B-QySnWs.css"
changed=0
echo 'Verified static release 152d190'
