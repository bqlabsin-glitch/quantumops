#!/bin/bash
set -eu
root=$(pwd)
export HOME=$(mktemp -d)
trap 'rm -rf "$HOME"' EXIT
mkdir -p "$HOME/quantumops/frontend/src" "$HOME/bin"
export PATH="$HOME/bin:$PATH" SSH_ORIGINAL_COMMAND=release-152d190
export candidate="$root/frontend/src/App.jsx"
cat >"$HOME/bin/curl" <<'MOCK'
#!/bin/bash
case $4 in
  *raw.githubusercontent*) cp "$candidate" "$6";;
  */login) echo '/src/main.jsx' > "$6";;
  */App.jsx) if [[ $mode == unhealthy ]] && grep -q 'Could not confirm the change' frontend/src/App.jsx; then exit 1; fi; cp frontend/src/App.jsx "$6";;
  *) exit 2;;
esac
MOCK
printf '#!/bin/bash\nexit 0\n' > "$HOME/bin/sleep"
cp "$HOME/bin/sleep" "$HOME/bin/git"
cat >"$HOME/bin/chromium" <<'MOCK'
#!/bin/bash
if [[ $mode == blank ]] && grep -q 'Could not confirm the change' frontend/src/App.jsx; then exit 0; fi
echo 'type="email" type="password" Sign in securely'
MOCK
chmod +x "$HOME/bin/"*
target="$HOME/quantumops/frontend/src/App.jsx"
cp "$1" "$target"
if mode=unhealthy bash release/frontend.sh; then exit 1; fi
cmp "$1" "$target"
if mode=blank bash release/frontend.sh; then exit 1; fi
cmp "$1" "$target"
mode=ok bash release/frontend.sh
cmp "$candidate" "$target"
if mode=ok bash release/frontend.sh; then exit 1; fi
echo 'PASS rollback, success and drift refusal'
