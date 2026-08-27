#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."

# 1. System base dependencies (Ubuntu Cloud Agent)
sudo apt-get update
sudo apt-get install -y git curl wget ca-certificates unzip tar jq \
  python3 python3-venv python3-pip pipx \
  openjdk-17-jdk nodejs npm

python3 -m pipx ensurepath || true
export PATH="$HOME/.local/bin:$PATH"

# 2. Submodules (CTF stack)
git submodule update --init --recursive || true

# 3. Bootstrap core CLI tools via reverse-skill manifest
bash skills/scripts/bootstrap-reverse.sh jadx apktool r2 || true

# 3b. frida-tools via pipx. The distro pipx is older than the manifest pin, so
# the manifest bootstrap's pip-based pipx upgrade fails under PEP 668. Install
# the manifest-pinned frida-tools directly with the pipx that ships in the image.
FRIDA_PKG="$(jq -r '.capabilities[] | select(.name=="frida").pipPackage' skills/scripts/bootstrap-manifest.json)"
if [ -n "$FRIDA_PKG" ] && [ "$FRIDA_PKG" != "null" ]; then
  pipx install "$FRIDA_PKG" || pipx upgrade "${FRIDA_PKG%%==*}" || true
fi

# 3c. Expose GitHub-release tools (jadx) on PATH for interactive shells. The
# bootstrap installs jadx under ~/tools/jadx/bin, which is only on PATH inside
# the bootstrap process; symlink into ~/.local/bin (persistently on PATH) so it
# is runnable from fresh shells and matches what the tool index reports.
mkdir -p "$HOME/.local/bin"
JADX_BIN="${REVERSE_SKILL_TOOLS_DIR:-$HOME/tools}/jadx/bin"
if [ -x "$JADX_BIN/jadx" ]; then
  ln -sf "$JADX_BIN/jadx" "$HOME/.local/bin/jadx"
  [ -x "$JADX_BIN/jadx-gui" ] && ln -sf "$JADX_BIN/jadx-gui" "$HOME/.local/bin/jadx-gui"
fi

# 4. Generate machine-local tool index (README_AI section 0 requirement)
bash skills/scripts/refresh-tool-index.sh

# 5. Smoke validation
bash skills/scripts/master-route.sh --hint "offline apk static analysis" || true
python3 --version && node --version && java -version
echo "reverse-skill cloud environment ready"
