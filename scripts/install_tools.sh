#!/usr/bin/env bash
# -----------------------------------------------------------------------------
# install_tools.sh  -  install the open-source toolchain on Ubuntu 24.04
#
# Used by CI and for a fresh local machine (WSL2 works too). Installs:
#   Verilator (built from source, cocotb 2.x needs >= 5.036)
#   Verible   (prebuilt static release)
#   Yosys + SymbiYosys + Z3 (for formal)
#   Python requirements (cocotb, numpy, pytest, ...)
#
# Usage: scripts/install_tools.sh [verilator|verible|formal|python|all]
# Tools go to $TOOLS_PREFIX (default ~/.local/eda); add $TOOLS_PREFIX/bin to PATH.
# -----------------------------------------------------------------------------
set -euo pipefail

VERILATOR_VERSION="${VERILATOR_VERSION:-v5.040}"
VERIBLE_VERSION="${VERIBLE_VERSION:-v0.0-3946-g851d3ff4}"
SBY_TAG="${SBY_TAG:-yosys-0.33}"   # match Ubuntu 24.04's yosys 0.33
TOOLS_PREFIX="${TOOLS_PREFIX:-$HOME/.local/eda}"
REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

mkdir -p "$TOOLS_PREFIX/bin"
SUDO=""; [ "$(id -u)" -ne 0 ] && SUDO="sudo"

install_verilator() {
  # Runtime needs (Verilator compiles the generated C++ with make + g++).
  $SUDO apt-get install -y --no-install-recommends make g++ perl python3
  if [ -x "$TOOLS_PREFIX/bin/verilator" ]; then
    echo "verilator already in $TOOLS_PREFIX"; return
  fi
  # No ccache: configure would bake it into every generated Makefile, which
  # then breaks on machines (or CI jobs) that restore the build without it.
  $SUDO apt-get install -y --no-install-recommends \
    git autoconf flex bison help2man libfl-dev
  local src; src="$(mktemp -d)"
  git clone --depth 1 --branch "$VERILATOR_VERSION" \
    https://github.com/verilator/verilator.git "$src/verilator"
  (cd "$src/verilator" && autoconf && ./configure --prefix="$TOOLS_PREFIX" \
     && make -j"$(nproc)" && make install)
}

install_verible() {
  if [ -x "$TOOLS_PREFIX/bin/verible-verilog-lint" ]; then
    echo "verible already in $TOOLS_PREFIX"; return
  fi
  local url="https://github.com/chipsalliance/verible/releases/download/${VERIBLE_VERSION}/verible-${VERIBLE_VERSION}-linux-static-x86_64.tar.gz"
  curl -fsSL "$url" | tar xz -C "$TOOLS_PREFIX" --strip-components=1
}

install_formal() {
  $SUDO apt-get install -y --no-install-recommends yosys z3 git make python3
  if ! command -v sby >/dev/null; then
    local src; src="$(mktemp -d)"
    git clone --depth 1 --branch "$SBY_TAG" https://github.com/YosysHQ/sby.git "$src/sby"
    make -C "$src/sby" install PREFIX="$TOOLS_PREFIX"
  fi
}

install_python() {
  python3 -m pip install -r "$REPO_ROOT/requirements.txt"
}

case "${1:-all}" in
  verilator) install_verilator ;;
  verible)   install_verible ;;
  formal)    install_formal ;;
  python)    install_python ;;
  all)       $SUDO apt-get update
             install_verilator; install_verible; install_formal; install_python ;;
  *)         echo "unknown target: $1" >&2; exit 1 ;;
esac
echo "Done. Add to PATH: export PATH=\"$TOOLS_PREFIX/bin:\$PATH\""
