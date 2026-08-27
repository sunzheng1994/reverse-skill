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
bash skills/scripts/bootstrap-reverse.sh jadx apktool frida r2 || true

# 4. Generate machine-local tool index (README_AI section 0 requirement)
bash skills/scripts/refresh-tool-index.sh

# 5. Smoke validation
bash skills/scripts/master-route.sh --hint "offline apk static analysis" || true
python3 --version && node --version && java -version
echo "reverse-skill cloud environment ready"
