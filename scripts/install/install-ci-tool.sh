#!/usr/bin/env bash
set -euo pipefail
SHELLCHECK_VERSION_PIN=0.11.0
SHELLCHECK_SHA256_PIN=8c3be12b05d5c177a04c29e3c78ce89ac86f1595681cab149b65b97c4e227198
SHELLCHECK_DARWIN_ARM64_SHA256_PIN=339b930feb1ea764467013cc1f72d09cd6b869ebf1013296ba9055ab2ffbd26f
SHELLCHECK_DARWIN_X86_64_SHA256_PIN=c2c15e08df0e8fbc374c335b230a7ee958c313fa5714817a59aa59f1aa594f51
SHELLCHECK_LINUX_ARM64_SHA256_PIN=68a8133197a50beb8803f8d42f9908d1af1c5540d4bb05fdfca8c1fa47decefc
UV_VERSION_PIN=0.12.3
UV_SHA256_PIN=600cf9a742aca00d292673b16b5acffaa7b8c269a364ad0c2e79498dcb1fe101
fail() { printf 'install-ci-tool: %s\n' "$*" >&2; exit 1; }
[ "$#" -eq 1 ] || fail "usage: install-ci-tool.sh shellcheck|uv"
tool="$1"
os="$(uname -s)"; arch="$(uname -m)"
case "$tool" in
  shellcheck)
    version="$SHELLCHECK_VERSION_PIN"
    [ "${SHELLCHECK_VERSION:-$version}" = "$version" ] || fail "ShellCheck workflow pin differs from installer"
    case "$os/$arch" in
      Linux/x86_64)
        digest="$SHELLCHECK_SHA256_PIN"; asset=279056942 ;;
      Linux/aarch64|Linux/arm64)
        digest="$SHELLCHECK_LINUX_ARM64_SHA256_PIN"; asset=336391401 ;;
      Darwin/x86_64)
        digest="$SHELLCHECK_DARWIN_X86_64_SHA256_PIN"; asset=336391375 ;;
      Darwin/arm64|Darwin/aarch64)
        digest="$SHELLCHECK_DARWIN_ARM64_SHA256_PIN"; asset=336391359 ;;
      *) fail "unsupported platform: $os/$arch" ;;
    esac
    [ "${SHELLCHECK_SHA256:-$SHELLCHECK_SHA256_PIN}" = "$SHELLCHECK_SHA256_PIN" ] || fail "ShellCheck workflow checksum differs from installer"
    repository=koalaman/shellcheck; directory="shellcheck-v${version}"
    binaries=(shellcheck) ;;
  uv)
    [ "$os" = Linux ] && [ "$arch" = x86_64 ] || fail "unsupported platform: $os/$arch"
    version="$UV_VERSION_PIN"; digest="$UV_SHA256_PIN"
    [ "${UV_VERSION:-$version}" = "$version" ] || fail "uv workflow pin differs from installer"
    asset=505387817; repository=astral-sh/uv; directory=uv-x86_64-unknown-linux-gnu
    binaries=(uv uvx) ;;
  *) fail "unknown tool: $tool" ;;
esac
cache="${HOME}/.cache/harness-ci-tools"
mkdir -p "$cache"
if [ -n "${RUNNER_TEMP:-}" ]; then
  mkdir -p "$RUNNER_TEMP"
  work_root="$RUNNER_TEMP"
else
  work_root="$cache"
fi
archive="${cache}/${tool}-${version}-${os}-${arch}-${digest}.tar"
TMP_DIR="$(mktemp -d "${work_root}/ci-tool.XXXXXX")"
trap 'rm -rf "$TMP_DIR"' EXIT
verify() {
  printf '%s  %s\n' "$digest" "$1" | shasum -a 256 --check - \
    || fail "$tool archive checksum mismatch"
}
if [ -f "$archive" ]; then
  verify "$archive"
  printf 'Verified cached %s %s\n' "$tool" "$version"
else
  headers=(--header 'Accept: application/octet-stream')
  if [ -n "${GH_TOKEN:-${GITHUB_TOKEN:-}}" ]; then
    # Fixed public tool assets use the supplied CI service token, not a
    # developer account binding. Repository lifecycle operations stay separate.
    headers+=(--header "Authorization: Bearer ${GH_TOKEN:-$GITHUB_TOKEN}")
  fi
  downloaded=0
  for attempt in 1 2 3; do
    status=0
    http="$(curl --fail --location --silent --show-error \
      --proto '=https' --proto-redir '=https' \
      --connect-timeout 5 --max-time 20 "${headers[@]}" \
      "https://api.github.com/repos/${repository}/releases/assets/${asset}" \
      --output "${TMP_DIR}/download" --write-out '%{http_code}')" || status=$?
    if [ "$status" -eq 0 ]; then downloaded=1; break; fi
    printf 'API download failed: tool=%s attempt=%s HTTP=%s curl=%s\n' "$tool" "$attempt" "$http" "$status" >&2
    case "$status:$http" in
      6:*|7:*|28:*|22:408|22:429|22:500|22:502|22:503|22:504) ;;
      *) fail "$tool download failed permanently" ;;
    esac
    [ "$attempt" -eq 3 ] || sleep 1
  done
  [ "$downloaded" -eq 1 ] || fail "$tool download exhausted three attempts"
  verify "${TMP_DIR}/download"
  mv "${TMP_DIR}/download" "$archive"
fi
tar -xf "$archive" -C "$TMP_DIR"
if [ -n "${RUNNER_TEMP:-}" ] && [ -n "${GITHUB_PATH:-}" ]; then
  bin="${RUNNER_TEMP}/harness-ci-bin"
else
  bin="${cache}/bin"
fi
mkdir -p "$bin"
for binary in "${binaries[@]}"; do
  install -m 755 "${TMP_DIR}/${directory}/${binary}" "${bin}/${binary}"
done
output="$("${bin}/${tool}" --version)"
case "$tool" in
  shellcheck) actual="$(awk '$1 == "version:" {print $2; exit}' <<<"$output")" ;;
  uv) actual="$(awk '$1 == "uv" {print $2; exit}' <<<"$output")" ;;
esac
[ "$actual" = "$version" ] || fail "$tool version mismatch: expected $version, got $actual"
if [ -n "${GITHUB_PATH:-}" ]; then
  printf '%s\n' "$bin" >>"$GITHUB_PATH"
fi
printf 'Installed %s %s from verified archive\n' "$tool" "$version"
if [ -z "${GITHUB_PATH:-}" ] && [ "$tool" = shellcheck ]; then
  # shellcheck disable=SC2016 # The dollar expansion is part of the literal local PATH command.
  printf 'For local use: export PATH="%s:$PATH"\n' "$bin"
fi
