#!/usr/bin/env bash
set -euo pipefail
SHELLCHECK_VERSION_PIN=0.12.0
SHELLCHECK_SHA256_PIN=28827970d4166f58329182a0593f506ea54b40e34f18414ff43392baff9dc754
SHELLCHECK_DARWIN_ARM64_SHA256_PIN=4ea9ce683eb2a3350fb87940161b0c2c15e5d98dff3f410860401c9c9664c11a
SHELLCHECK_DARWIN_X86_64_SHA256_PIN=31b90f7479ff233e612e5a30b8120bd16194bc7453e9dfdbec40328ad791850a
SHELLCHECK_LINUX_ARM64_SHA256_PIN=ce1d8583a588c1065afc6808ee2d80746d463228323281e625300b3c5df35491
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
        digest="$SHELLCHECK_SHA256_PIN"; asset=825569156 ;;
      Linux/aarch64|Linux/arm64)
        digest="$SHELLCHECK_LINUX_ARM64_SHA256_PIN"; asset=825569078 ;;
      Darwin/x86_64)
        digest="$SHELLCHECK_DARWIN_X86_64_SHA256_PIN"; asset=825569011 ;;
      Darwin/arm64|Darwin/aarch64)
        digest="$SHELLCHECK_DARWIN_ARM64_SHA256_PIN"; asset=825569010 ;;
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
