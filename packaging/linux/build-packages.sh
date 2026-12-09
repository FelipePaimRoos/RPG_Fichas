#!/usr/bin/env bash
# Gera os pacotes .deb e .rpm do app Linux. Requer nfpm no PATH.
# Uso: packaging/linux/build-packages.sh [diretorio-de-saida]
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
BUNDLE="$ROOT/build/linux/x64/release/bundle"
OUT="${1:-$ROOT/dist}"

if [[ ! -x "$BUNDLE/rpg_fichas" ]]; then
  echo "Bundle não encontrado em $BUNDLE. Rode 'flutter build linux --release' antes." >&2
  exit 1
fi

if [[ -z "${VERSION:-}" ]]; then
  VERSION="$(sed -nE 's/^version:[[:space:]]*([^+[:space:]]+).*/\1/p' "$ROOT/pubspec.yaml")"
fi

if [[ ! "$VERSION" =~ ^[0-9]([0-9A-Za-z.+~-]*[0-9A-Za-z+~])?$ ]]; then
  echo "Versão inválida para empacotamento: '$VERSION'. Defina VERSION ou ajuste version: no pubspec.yaml." >&2
  exit 1
fi

mkdir -p "$OUT"
OUT="$(cd "$OUT" && pwd)"
cd "$ROOT"

VERSION="$VERSION" nfpm package --config packaging/linux/nfpm.yaml --packager deb --target "$OUT"
VERSION="$VERSION" nfpm package --config packaging/linux/nfpm.yaml --packager rpm --target "$OUT"
