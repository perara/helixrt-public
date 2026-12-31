#!/usr/bin/env bash
# HelixRT v3 — Verified Student & Educator Installer (Linux & macOS)
#
# Usage:
#   curl -fsSL https://perara.github.io/helixrt-public/install.sh | bash
#   ./install.sh [--method deb|portable|dmg] [--prefix DIR] [--version TAG] [--dry-run] [--verify-only]

set -euo pipefail

RELEASES_URL="${HELIXRT_RELEASES_URL:-https://perara.github.io/helixrt-public/releases/latest.json}"
METHOD="auto"
PREFIX="${HOME}/.local"
REQ_VERSION=""
DRY_RUN=0
VERIFY_ONLY=0

usage() {
    cat <<'EOF'
HelixRT v3 Installer (Linux & macOS)

Options:
  --releases-url <url>  Override releases/latest.json URL
  --version <tag>       Verify/expect a specific release tag (e.g. v2026.12.29.0512)
  --method <mode>       auto | deb | portable | dmg
  --prefix <dir>        Portable install prefix (default: ~/.local)
  --dry-run             Resolve platform & artifact and print install plan without modifying system
  --verify-only         Download & verify SHA-256 without installing
  -h, --help            Show this help message
EOF
}

while [ $# -gt 0 ]; do
    case "$1" in
        --releases-url)
            [ $# -ge 2 ] || { echo "ERROR: --releases-url requires a value" >&2; exit 2; }
            RELEASES_URL="$2"
            shift 2
            ;;
        --version)
            [ $# -ge 2 ] || { echo "ERROR: --version requires a value" >&2; exit 2; }
            REQ_VERSION="$2"
            shift 2
            ;;
        --method)
            [ $# -ge 2 ] || { echo "ERROR: --method requires a value" >&2; exit 2; }
            METHOD="$2"
            shift 2
            ;;
        --prefix)
            [ $# -ge 2 ] || { echo "ERROR: --prefix requires a value" >&2; exit 2; }
            PREFIX="$2"
            shift 2
            ;;
        --dry-run)
            DRY_RUN=1
            shift
            ;;
        --verify-only)
            VERIFY_ONLY=1
            shift
            ;;
        -h|--help)
            usage
            exit 0
            ;;
        *)
            echo "ERROR: Unknown option: $1" >&2
            usage >&2
            exit 2
            ;;
    esac
done

log() {
    printf '[helixrt-install] %s\n' "$*"
}

die() {
    printf '[helixrt-install] ERROR: %s\n' "$*" >&2
    exit 1
}

command -v curl >/dev/null 2>&1 || die "curl is required"
if [ "$(uname -s)" != "Darwin" ]; then
    command -v python3 >/dev/null 2>&1 || die "python3 is required"
fi

detect_platform() {
    local os arch
    os="$(uname -s)"
    arch="$(uname -m)"
    case "${os}:${arch}" in
        Linux:x86_64|Linux:amd64) printf 'linux-x86_64' ;;
        Linux:aarch64|Linux:arm64) printf 'linux-arm64' ;;
        Darwin:arm64|Darwin:aarch64) printf 'macos-arm64' ;;
        Darwin:x86_64) printf 'macos-x86_64' ;;
        *) die "Unsupported platform: ${os} ${arch}" ;;
    esac
}

PLATFORM="$(detect_platform)"
if [ "${METHOD}" = "auto" ]; then
    case "${PLATFORM}" in
        linux-*)
            if command -v apt-get >/dev/null 2>&1 && command -v dpkg >/dev/null 2>&1; then
                METHOD="deb"
            else
                METHOD="portable"
            fi
            ;;
        macos-*)
            METHOD="dmg"
            ;;
    esac
fi

TMP_DIR="$(mktemp -d "${TMPDIR:-/tmp}/helixrt-install.XXXXXX")"
trap 'rm -rf "${TMP_DIR}"' EXIT

log "Platform: ${PLATFORM} | Method: ${METHOD}"
log "Fetching release manifest: ${RELEASES_URL}"
curl -fsSL --proto '=https,http' --max-time 20 -o "${TMP_DIR}/releases.json" "${RELEASES_URL}"

# macOS ships no Python (python3 is a stub that asks to install Xcode tools), so use its
# built-in JavaScript there.
resolve_artifact() {
    if [ "$(uname -s)" = "Darwin" ]; then
        osascript -l JavaScript - "$@" <<'JS'
function run(argv) {
    ObjC.import('Foundation');
    const text = $.NSString.stringWithContentsOfFileEncodingError(argv[0], $.NSUTF8StringEncoding, null).js;
    const doc = JSON.parse(text), plat = argv[1], method = argv[2], want = argv[3];
    if (doc.schema_version !== 'helixrt.public.releases/v1') throw new Error('Unexpected release manifest schema');
    if (want && doc.tag !== want && doc.version !== want.replace(/^v/, '')) throw new Error('Requested version ' + want + ' does not match manifest tag ' + doc.tag);
    const chosen = (((doc.platforms || {})[plat] || {}).artifacts || []).find(a => a.kind === method);
    if (!chosen) throw new Error("No '" + method + "' package published for " + plat);
    return [doc.tag, chosen.filename, chosen.url, chosen.sha256 || '', doc.checksums_url, chosen.kind].join('\n');
}
JS
        return
    fi
    python3 - "$@" <<'PY'
import json, sys
doc = json.load(open(sys.argv[1], "r", encoding="utf-8"))
plat, method, req_ver = sys.argv[2], sys.argv[3], sys.argv[4]
assert doc.get("schema_version") == "helixrt.public.releases/v1", "Unexpected release manifest schema"
if req_ver and doc.get("tag") != req_ver and doc.get("version") != req_ver.lstrip("v"):
    raise SystemExit(f"Requested version {req_ver} does not match manifest tag {doc.get('tag')}")
entry = doc.get("platforms", {}).get(plat)
if not entry:
    raise SystemExit(f"No release artifacts published for platform {plat}")
artifacts = entry.get("artifacts", [])
chosen = next((a for a in artifacts if a.get("kind") == method), None)
if chosen is None:
    raise SystemExit(f"No '{method}' package published for {plat}")
print(doc.get("tag", ""))
print(chosen.get("filename", ""))
print(chosen.get("url", ""))
print(chosen.get("sha256") or "")
print(doc.get("checksums_url", ""))
print(chosen.get("kind", ""))
PY
}
RESOLVED="$(resolve_artifact "${TMP_DIR}/releases.json" "${PLATFORM}" "${METHOD}" "${REQ_VERSION}")"

TAG="$(printf '%s\n' "${RESOLVED}" | sed -n '1p')"
FILENAME="$(printf '%s\n' "${RESOLVED}" | sed -n '2p')"
ARTIFACT_URL="$(printf '%s\n' "${RESOLVED}" | sed -n '3p')"
PINNED_SHA="$(printf '%s\n' "${RESOLVED}" | sed -n '4p')"
CHECKSUMS_URL="$(printf '%s\n' "${RESOLVED}" | sed -n '5p')"
ACTUAL_KIND="$(printf '%s\n' "${RESOLVED}" | sed -n '6p')"

log "Resolved ${TAG}: ${FILENAME} (${ACTUAL_KIND})"
log "Download URL: ${ARTIFACT_URL}"
log "Checksums URL: ${CHECKSUMS_URL}"

if [ "${DRY_RUN}" = "1" ]; then
    log "Dry run complete — no files downloaded or modified."
    if [ "${ACTUAL_KIND}" = "deb" ]; then
        log "Plan: download ${FILENAME}, verify SHA-256, run sudo dpkg -i ${FILENAME}"
    elif [ "${ACTUAL_KIND}" = "dmg" ]; then
        log "Plan: download ${FILENAME}, verify SHA-256, mount DMG & copy 'HelixRT Studio.app' to /Applications"
    else
        log "Plan: download ${FILENAME}, verify SHA-256, extract into ${PREFIX}/bin"
    fi
    exit 0
fi

curl -fsSL --proto '=https,http' -o "${TMP_DIR}/${FILENAME}" "${ARTIFACT_URL}"

if [ -n "${PINNED_SHA}" ]; then
    EXPECTED_SHA="${PINNED_SHA}"
else
    log "Fetching SHA256SUMS for integrity verification..."
    curl -fsSL --proto '=https,http' -o "${TMP_DIR}/SHA256SUMS" "${CHECKSUMS_URL}"
    EXPECTED_SHA="$(awk -v fn="${FILENAME}" '$2 == fn || $2 == ("*" fn) { print tolower($1); exit }' "${TMP_DIR}/SHA256SUMS")"
    [ -n "${EXPECTED_SHA}" ] || die "Build '${FILENAME}' is not yet published in ${TAG} SHA256SUMS. Check https://perara.github.io/helixrt-public/ for available platforms."
fi

if command -v sha256sum >/dev/null 2>&1; then
    ACTUAL_SHA="$(sha256sum "${TMP_DIR}/${FILENAME}" | awk '{print tolower($1)}')"
else
    ACTUAL_SHA="$(shasum -a 256 "${TMP_DIR}/${FILENAME}" | awk '{print tolower($1)}')"
fi

[ "${ACTUAL_SHA}" = "${EXPECTED_SHA}" ] || die "SHA-256 mismatch for ${FILENAME}: expected ${EXPECTED_SHA}, got ${ACTUAL_SHA}"
log "✓ SHA-256 verified (${ACTUAL_SHA})"

if [ "${VERIFY_ONLY}" = "1" ]; then
    log "Verify-only mode complete."
    exit 0
fi

# HelixRT fetches and hands in assignments with Git. On a Mac, `git` can be a stub that asks to install it.
git --version >/dev/null 2>&1 || log "Git is missing. Install it before you open an assignment (Linux: your package manager, Mac: xcode-select --install)."

case "${ACTUAL_KIND}" in
    deb)
        log "Installing ${FILENAME} via dpkg (may prompt for sudo)..."
        sudo dpkg -i "${TMP_DIR}/${FILENAME}" || sudo apt-get install -f -y
        command -v helixrt-v3 >/dev/null 2>&1 || die "Installation did not complete. See the messages above."
        log "✓ Installed HelixRT Studio. Open it from your applications menu, or run: helixrt-v3 ui"
        ;;
    dmg)
        log "Opening ${FILENAME}..."
        hdiutil attach -nobrowse -quiet "${TMP_DIR}/${FILENAME}" -mountpoint "${TMP_DIR}/mnt"
        trap 'hdiutil detach -quiet "${TMP_DIR}/mnt" >/dev/null 2>&1 || true; rm -rf "${TMP_DIR}"' EXIT
        # Without administrator rights, install for this user only.
        APPS="${HELIXRT_APPLICATIONS_DIR:-/Applications}"
        [ -w "${APPS}" ] || { APPS="${HOME}/Applications"; mkdir -p "${APPS}"; }
        APP="${APPS}/HelixRT Studio.app"
        # macOS stops a signed app whose files are overwritten in place, so swap whole bundles.
        NEW="${APPS}/.HelixRT Studio.new.$$"
        OLD="${APPS}/.HelixRT Studio.old.$$"
        cp -R "${TMP_DIR}/mnt/HelixRT Studio.app" "${NEW}" || { rm -rf "${NEW}"; die "Could not copy the app to ${APPS}."; }
        if [ -e "${APP}" ]; then
            mv "${APP}" "${OLD}" || { rm -rf "${NEW}"; die "Could not replace ${APP}."; }
        fi
        if ! mv "${NEW}" "${APP}"; then
            [ ! -e "${OLD}" ] || mv "${OLD}" "${APP}"
            rm -rf "${NEW}"
            die "Could not install ${APP}."
        fi
        rm -rf "${OLD}"
        log "✓ Installed '${APP}'. If HelixRT is open, close it and open it again."
        ;;
    portable)
        mkdir -p "${PREFIX}/bin" "${TMP_DIR}/extract"
        tar -xzf "${TMP_DIR}/${FILENAME}" -C "${TMP_DIR}/extract"
        BIN_FOUND="$(find "${TMP_DIR}/extract" -type f -name 'helixrt-v3' | head -n1)"
        [ -n "${BIN_FOUND}" ] || die "Could not find helixrt-v3 binary inside ${FILENAME}"
        install -m 0755 "${BIN_FOUND}" "${PREFIX}/bin/helixrt-v3"
        log "✓ Installed ${PREFIX}/bin/helixrt-v3"
        log "Start it with: ${PREFIX}/bin/helixrt-v3 ui"
        ;;
    *)
        die "Unsupported artifact kind: ${ACTUAL_KIND}"
        ;;
esac
