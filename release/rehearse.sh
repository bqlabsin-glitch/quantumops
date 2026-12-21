#!/bin/bash
# Run from the workflow checkout with the candidate dist as argument.
set -euo pipefail
dist=$(realpath "$1")
sandbox=$(mktemp -d)
trap 'rm -rf "$sandbox"' EXIT
mkdir -p "$sandbox/live" "$sandbox/old/assets" "$sandbox/bin"
echo '/assets/index-eciBc2G9.js /assets/index-B-QySnWs.css' > "$sandbox/old/index.html"
touch "$sandbox/old/assets/index-eciBc2G9.js" "$sandbox/old/assets/index-B-QySnWs.css"
ln -s "$sandbox/old" "$sandbox/live/current"
sed -e "s|^live=.*|live=$sandbox/live|" -e "s|^old=.*|old=$sandbox/old|" release/frontend.sh > "$sandbox/deploy"
cat > "$sandbox/bin/curl" <<'MOCK'
#!/bin/bash
path=${4#https://bqlabs.in/}
[[ $path != quantum-ops/login ]] || path=index.html
if [[ $path == *.css && $mode == fail && $(readlink current) == */152d190.* ]]; then exit 1; fi
cp "current/$path" "$6"
MOCK
chmod +x "$sandbox/bin/curl"
export PATH="$sandbox/bin:$PATH" SSH_ORIGINAL_COMMAND=release-152d190
cat "$dist/index.html" "$dist/assets/index-3xBmTUZb.js" "$dist/assets/index-B-QySnWs.css" | gzip -n | base64 -w0 | base64 -d | gzip -d > "$sandbox/payload"
if mode=ok bash "$sandbox/deploy" </dev/null; then exit 1; fi
if mode=fail bash "$sandbox/deploy" < "$sandbox/payload" >"$sandbox/rollback"; then exit 1; fi
grep -Fx 'Previous release restored' "$sandbox/rollback"
[[ $(readlink "$sandbox/live/current") == "$sandbox/old" ]]
mode=ok bash "$sandbox/deploy" < "$sandbox/payload"
cmp "$sandbox/live/current/index.html" "$dist/index.html"
if mode=ok bash "$sandbox/deploy" < "$sandbox/payload"; then exit 1; fi
echo 'PASS invalid input, rollback, publish, repeat refusal'
