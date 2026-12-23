#!/usr/bin/env bash
# Checks the workflows with actionlint and zizmor, pinned by checksum. Linux only.
set -euo pipefail
cd "$(dirname "$0")/.."
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

get() { # URL SHA256 FILE
  curl -fsSL --retry 3 -o "$tmp/$3" "$1"
  echo "$2  $tmp/$3" | sha256sum --check --quiet
}

actionlint=https://github.com/rhysd/actionlint/releases/download/v1.7.12/actionlint_1.7.12_linux
zizmor=https://files.pythonhosted.org/packages
case "$(uname -m)" in
aarch64)
  get "${actionlint}_arm64.tar.gz" 325e971b6ba9bfa504672e29be93c24981eeb1c07576d730e9f7c8805afff0c6 actionlint.tgz
  get "$zizmor/9f/34/17f1f41e41c9ca5a2f8e9f9b33a9f439d2838a339cf774ded871e69197b1/zizmor-1.33.1-py3-none-manylinux_2_24_aarch64.whl" \
    0927b0f2f86d67a98444ae7fe2529963e29ffc3acff73e588f479f33361c926c zizmor.whl
  ;;
x86_64)
  get "${actionlint}_amd64.tar.gz" 8aca8db96f1b94770f1b0d72b6dddcb1ebb8123cb3712530b08cc387b349a3d8 actionlint.tgz
  get "$zizmor/49/bf/89961bcb9034e7c25af39f6e9d65d37eff9314b49034c2e2bb70ae42d818/zizmor-1.33.1-py3-none-manylinux_2_28_x86_64.whl" \
    49eb92a95347e7da58c3123e4d5b297dbb6fe8ecc328e9db68df14c08e25e151 zizmor.whl
  ;;
*)
  echo "no tools for $(uname -m)" >&2
  exit 1
  ;;
esac
tar -xzf "$tmp/actionlint.tgz" -C "$tmp" actionlint
python3 -m zipfile -e "$tmp/zizmor.whl" "$tmp/wheel"
install -m 0755 "$tmp"/wheel/*.data/scripts/zizmor "$tmp/zizmor"

"$tmp/actionlint" -color
"$tmp/zizmor" --offline .github
