#!/bin/sh
# Cross-platform POSIX installer for Tempodon (macOS arm64/x86_64 & Linux arm64/x86_64).
# Downloads the official release tarball + SHA-256 checksum, verifies integrity
# before unpacking, and installs binaries, examples, manpages, and completions.
#
# Quick install:
#   curl -fsSL https://raw.githubusercontent.com/fischerjulian/homebrew-tap/main/install.sh | sh
#
# Options:
#   --version <X.Y.Z|latest>   Release version to install (default: latest)
#   --prefix <DIR>             Install prefix (default: ~/.local, or /usr/local if root)
#   --repo <owner/repo>        GitHub Releases repository (default: fischerjulian/homebrew-tap)
#   --base-url <URL>           Custom base URL hosting tempodon-v<ver>-<target>.tar.gz (e.g. S3/CloudFront)
set -eu

VERSION="${TEMPODON_VERSION:-latest}"
REPO="${TEMPODON_RELEASE_REPO:-fischerjulian/homebrew-tap}"
BASE_URL="${TEMPODON_BASE_URL:-}"
PREFIX="${TEMPODON_PREFIX:-}"

while [ "$#" -gt 0 ]; do
  case "$1" in
    --version)
      VERSION="$2"
      shift 2
      ;;
    --prefix)
      PREFIX="$2"
      shift 2
      ;;
    --repo)
      REPO="$2"
      shift 2
      ;;
    --base-url)
      BASE_URL="${2%/}"
      shift 2
      ;;
    -h|--help)
      sed -n '2,14p' "$0"
      exit 0
      ;;
    *)
      echo "install.sh: unknown option '$1'" >&2
      exit 2
      ;;
  esac
done

if [ -z "$PREFIX" ]; then
  if [ "$(id -u)" -eq 0 ]; then
    PREFIX="/usr/local"
  else
    PREFIX="${HOME}/.local"
  fi
fi

need_cmd() {
  if ! command -v "$1" >/dev/null 2>&1; then
    echo "install.sh: required command '$1' not found" >&2
    exit 1
  fi
}

need_cmd tar
need_cmd uname

DOWNLOADER=""
if command -v curl >/dev/null 2>&1; then
  DOWNLOADER="curl"
elif command -v wget >/dev/null 2>&1; then
  DOWNLOADER="wget"
else
  echo "install.sh: either 'curl' or 'wget' is required" >&2
  exit 1
fi

download_file() {
  url="$1"
  dest="$2"
  if [ "$DOWNLOADER" = "curl" ]; then
    curl -fsSL --retry 3 --retry-delay 1 -o "$dest" "$url"
  else
    wget -q -O "$dest" "$url"
  fi
}

OS="$(uname -s)"
ARCH="$(uname -m)"

case "${OS}" in
  Darwin)
    case "${ARCH}" in
      arm64|aarch64) TARGET="aarch64-apple-darwin" ;;
      x86_64|amd64)  TARGET="x86_64-apple-darwin" ;;
      *)
        echo "install.sh: unsupported macOS architecture: ${ARCH}" >&2
        exit 1
        ;;
    esac
    ;;
  Linux)
    case "${ARCH}" in
      arm64|aarch64) TARGET="aarch64-unknown-linux-gnu" ;;
      x86_64|amd64)  TARGET="x86_64-unknown-linux-gnu" ;;
      *)
        echo "install.sh: unsupported Linux architecture: ${ARCH}" >&2
        exit 1
        ;;
    esac
    ;;
  *)
    echo "install.sh: unsupported operating system: ${OS}" >&2
    exit 1
    ;;
esac

if [ "$VERSION" = "latest" ]; then
  if [ -n "$BASE_URL" ]; then
    echo "install.sh: --version <X.Y.Z> is required when using --base-url" >&2
    exit 2
  fi
  echo "Resolving latest Tempodon release from github.com/${REPO}..."
  if [ "$DOWNLOADER" = "curl" ]; then
    EFFECTIVE_URL="$(curl -fsSL -o /dev/null -w '%{url_effective}' "https://github.com/${REPO}/releases/latest")"
  else
    EFFECTIVE_URL="$(wget --max-redirect=5 -S -O /dev/null "https://github.com/${REPO}/releases/latest" 2>&1 | awk '/Location:/ {url=$2} END {gsub(/\r/,"",url); print url}')"
  fi
  TAG="${EFFECTIVE_URL##*/}"
  VERSION="${TAG#v}"
  if [ -z "$VERSION" ] || [ "$VERSION" = "latest" ] || [ "$VERSION" = "releases" ]; then
    echo "install.sh: failed to resolve latest release tag from ${EFFECTIVE_URL}" >&2
    exit 1
  fi
else
  VERSION="${VERSION#v}"
  TAG="v${VERSION}"
fi

PKG_NAME="tempodon-${TAG}-${TARGET}"
ARCHIVE="${PKG_NAME}.tar.gz"
if [ -n "$BASE_URL" ]; then
  ARCHIVE_URL="${BASE_URL}/${ARCHIVE}"
  SHA_URL="${BASE_URL}/${ARCHIVE}.sha256"
else
  ARCHIVE_URL="https://github.com/${REPO}/releases/download/${TAG}/${ARCHIVE}"
  SHA_URL="https://github.com/${REPO}/releases/download/${TAG}/${ARCHIVE}.sha256"
fi

TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT

echo "Downloading Tempodon ${TAG} (${TARGET})..."
download_file "$ARCHIVE_URL" "${TMP_DIR}/${ARCHIVE}"
download_file "$SHA_URL" "${TMP_DIR}/${ARCHIVE}.sha256"

EXPECTED_SHA="$(awk '{print $1; exit}' "${TMP_DIR}/${ARCHIVE}.sha256")"
if command -v sha256sum >/dev/null 2>&1; then
  ACTUAL_SHA="$(sha256sum "${TMP_DIR}/${ARCHIVE}" | awk '{print $1}')"
elif command -v shasum >/dev/null 2>&1; then
  ACTUAL_SHA="$(shasum -a 256 "${TMP_DIR}/${ARCHIVE}" | awk '{print $1}')"
else
  echo "install.sh: neither sha256sum nor shasum found to verify archive integrity" >&2
  exit 1
fi

if [ "$EXPECTED_SHA" != "$ACTUAL_SHA" ]; then
  echo "install.sh: SHA-256 mismatch for ${ARCHIVE}!" >&2
  echo "  expected: ${EXPECTED_SHA}" >&2
  echo "  actual  : ${ACTUAL_SHA}" >&2
  exit 1
fi
echo "SHA-256 verified (${ACTUAL_SHA})"

tar -xzf "${TMP_DIR}/${ARCHIVE}" -C "${TMP_DIR}"
UNPACKED="${TMP_DIR}/${PKG_NAME}"

mkdir -p \
  "${PREFIX}/bin" \
  "${PREFIX}/share/tempodon/examples" \
  "${PREFIX}/share/man/man1" \
  "${PREFIX}/share/doc/tempodon"

for bin in tempodon tempodon-studio tempodon-mcp tempodon-ingest-adsb tempodon-ingest-broker; do
  if [ -f "${UNPACKED}/bin/${bin}" ]; then
    cp -f "${UNPACKED}/bin/${bin}" "${PREFIX}/bin/${bin}"
    chmod 755 "${PREFIX}/bin/${bin}"
  fi
done

if [ -d "${UNPACKED}/examples" ]; then
  cp -f "${UNPACKED}/examples/"*.sql "${PREFIX}/share/tempodon/examples/" 2>/dev/null || true
fi
if [ -d "${UNPACKED}/man" ]; then
  cp -f "${UNPACKED}/man/"*.1 "${PREFIX}/share/man/man1/" 2>/dev/null || true
fi
if [ -d "${UNPACKED}/completions" ]; then
  mkdir -p \
    "${PREFIX}/share/zsh/site-functions" \
    "${PREFIX}/share/bash-completion/completions" \
    "${PREFIX}/share/fish/vendor_completions.d"
  [ -f "${UNPACKED}/completions/_tempodon" ] && cp -f "${UNPACKED}/completions/_tempodon" "${PREFIX}/share/zsh/site-functions/_tempodon"
  [ -f "${UNPACKED}/completions/tempodon.bash" ] && cp -f "${UNPACKED}/completions/tempodon.bash" "${PREFIX}/share/bash-completion/completions/tempodon"
  [ -f "${UNPACKED}/completions/tempodon.fish" ] && cp -f "${UNPACKED}/completions/tempodon.fish" "${PREFIX}/share/fish/vendor_completions.d/tempodon.fish"
fi
[ -f "${UNPACKED}/THIRD_PARTY_NOTICES.md" ] && cp -f "${UNPACKED}/THIRD_PARTY_NOTICES.md" "${PREFIX}/share/doc/tempodon/"
[ -f "${UNPACKED}/README.md" ] && cp -f "${UNPACKED}/README.md" "${PREFIX}/share/doc/tempodon/"

INSTALLED_VER="$("${PREFIX}/bin/tempodon" --version)"
echo ""
echo "Installed ${INSTALLED_VER} into ${PREFIX}"

case ":${PATH}:" in
  *":${PREFIX}/bin:"*) ;;
  *)
    echo ""
    echo "NOTE: ${PREFIX}/bin is not currently in your PATH. Add it with:"
    echo "  export PATH=\"${PREFIX}/bin:\$PATH\""
    ;;
esac

echo ""
echo "Quick Start:"
echo "  # Run the bundled 10-second moving-objects & streaming tour"
echo "  tempodon --db-dir /tmp/tempodon-demo -f ${PREFIX}/share/tempodon/examples/moving_objects.sql"
echo ""
echo "  # Start Arrow Flight SQL (:50051) + PostgreSQL Wire (:5432)"
echo "  tempodon --db-dir \${HOME}/.tempodon/data --flight 127.0.0.1:50051 --pgwire 127.0.0.1:5432"
echo ""
echo "  # Launch Tempodon Studio (http://127.0.0.1:8432)"
echo "  tempodon-studio --open"
