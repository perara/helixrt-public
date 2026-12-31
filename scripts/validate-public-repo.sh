#!/usr/bin/env bash
# HelixRT Public Repo Validator
#
# Verifies:
#   1. All JSON files parse cleanly & match required schema keys
#   2. All 4 detached Ed25519 `.sig` files are valid 128-hex lowercase signatures
#      that verify against the pinned key
#   3. All YAML workflows parse cleanly via PyYAML
#   4. `install.sh` passes `bash -n` and `--dry-run` against the staged `_site/`
#   5. Full local HTTP smoke test of the assembled GitHub Pages `_site/`

set -euo pipefail

export NO_PROXY="127.0.0.1,localhost,::1"
export no_proxy="127.0.0.1,localhost,::1"

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
PINNED_PUBKEY="032a1fd0cccd7796cb68f0384810b6c2defabb8f03786c78301ec00ed08fc05c"

TMP_DIR="$(mktemp -d "${TMPDIR:-/tmp}/helixrt-public-val.XXXXXX")"
SERVER_PID=""
cleanup() {
    if [ -n "${SERVER_PID}" ] && kill -0 "${SERVER_PID}" >/dev/null 2>&1; then
        kill "${SERVER_PID}" >/dev/null 2>&1 || true
        wait "${SERVER_PID}" >/dev/null 2>&1 || true
    fi
    rm -rf "${TMP_DIR}"
}
trap cleanup EXIT

echo "=== [1/5] JSON & schema validation ==="
python3 - "${REPO_ROOT}" "${PINNED_PUBKEY}" <<'PY'
import json, os, re, sys

root, pinned_pk = sys.argv[1], sys.argv[2]
json_count = 0
for dirpath, dirnames, filenames in os.walk(root):
    dirnames[:] = [d for d in dirnames if d not in (".git", "_site")]
    for fn in sorted(filenames):
        if fn.endswith(".json"):
            p = os.path.join(dirpath, fn)
            json.load(open(p, "r", encoding="utf-8"))
            json_count += 1
print(f"[PASS] {json_count} JSON files parsed cleanly")

rt = json.load(open(os.path.join(root, "config", "runtime-config.json"), encoding="utf-8"))
assert rt["schema_version"] == "helixrt.public.runtime/v1"
assert "primary" in rt["s3_storage"]
assert rt["integrity_policy"]["require_sha256"] is True

cat = json.load(open(os.path.join(root, "config", "images-catalog.json"), encoding="utf-8"))
assert cat["schema_version"] == "helixrt.public.images/v1"
assert len(cat["images"]) >= 1

rel = json.load(open(os.path.join(root, "releases", "latest.json"), encoding="utf-8"))
assert rel["schema_version"] == "helixrt.public.releases/v1"
assert re.fullmatch(r"[0-9a-f]{64}", rel["manifest_pubkey_ed25519_hex"])
assert rel["manifest_pubkey_ed25519_hex"] == pinned_pk
assert "containers" not in rel, "releases/latest.json must NOT expose server containers"
for plat in ("linux-x86_64", "linux-arm64", "windows-x86_64", "macos-arm64", "macos-x86_64"):
    assert plat in rel["platforms"] and len(rel["platforms"][plat]["artifacts"]) >= 1
base = "https://github.com/perara/helixrt-public/releases/download/"
assert re.fullmatch(r"[0-9]{4}\.[0-9]{2}\.[0-9]{2}\.[0-9]{4}", rel["version"])
assert rel["tag"] == "v" + rel["version"]
installers = base + rel["tag"] + "/"
assert rel["checksums_url"] == installers + "SHA256SUMS"
for platform in rel["platforms"].values():
    for file in platform["artifacts"]:
        assert file["url"] == installers + file["filename"]

ids = {image["id"] for image in cat["images"]}
assert cat["default_image_id"] in ids
for channel in ("stable", "exam-lockdown"):
    path = os.path.join(root, "channels", channel + ".json")
    assert json.load(open(path, encoding="utf-8"))["pinned_default_image_id"] in ids
images = base + "images-" + str(cat["catalog_revision"]) + "/"
for image in cat["images"]:
    for part in (image["kernel"], image["initramfs"], image.get("rootfs")):
        if part is not None:
            assert part["presigned_url"].startswith(images), image["id"]
print("[PASS] Installer and VM downloads use their own release tags and both channels resolve")

# Verify zero private `perara/helixrt` URL leaks, zero old dual-license strings,
# and zero server/hosting/container content leaked into public student assets.
import re as _re
private_pat = _re.compile(r"github\.com/perara/helixrt(?!-public)(?:[\"/'\s]|$)")
forbidden_hosting_terms = (
    "edge-gateway",
    "helixrt-edge",
    "ghcr.io",
    "kubectl",
    "k3s",
    "podman",
    "docker pull",
    "dev-up.sh",
    "/proctor",
    "minio",
    "caddy",
)
for rel_p in ("site/index.html", "site/app.js", "releases/latest.json", "install.sh", "install.ps1", "README.md", "SECURITY.md", "LICENSE", "THIRD_PARTY_LICENSES.md"):
    full_p = os.path.join(root, rel_p)
    txt = open(full_p, "r", encoding="utf-8").read()
    low = txt.lower()
    if private_pat.search(txt):
        raise SystemExit(f"[FAIL] Private repository URL leaked into {rel_p}")
    if "Apache-2.0 OR GPL-2.0-only" in txt:
        raise SystemExit(f"[FAIL] Old dual-license string left in {rel_p}")
    for term in forbidden_hosting_terms:
        if term in low:
            raise SystemExit(f"[FAIL] Hosting/server term '{term}' leaked into student-only file {rel_p}")
print("[PASS] Zero private URL leaks, zero old license strings, and zero hosting/server leaks")
PY

echo "=== [2/5] Ed25519 detached signature checks ==="
for rel in \
    "config/runtime-config.json" \
    "config/images-catalog.json" \
    "channels/stable.json" \
    "channels/exam-lockdown.json"
do
    sig="${REPO_ROOT}/${rel}.sig"
    [ -f "${sig}" ] || { echo "[FAIL] Missing signature: ${sig}" >&2; exit 1; }
    python3 -c 'import re,sys; s=open(sys.argv[1]).read().strip(); assert re.fullmatch(r"[0-9a-f]{128}", s), f"bad sig in {sys.argv[1]}"' "${sig}"
done
echo "[PASS] All 4 detached Ed25519 .sig files present and 128-hex lowercase"

python3 - "${REPO_ROOT}" "${PINNED_PUBKEY}" <<'PY'
import sys
from cryptography.hazmat.primitives.asymmetric.ed25519 import Ed25519PublicKey
root, pinned = sys.argv[1:3]
key = Ed25519PublicKey.from_public_bytes(bytes.fromhex(pinned))
for rel in ("config/runtime-config.json", "config/images-catalog.json", "channels/stable.json", "channels/exam-lockdown.json"):
    path = f"{root}/{rel}"
    # Raises InvalidSignature, which fails the script.
    key.verify(bytes.fromhex(open(path + ".sig").read().strip()), open(path, "rb").read())
PY
echo "[PASS] All 4 signatures verify against the pinned key"

echo "=== [3/5] Workflow YAML & installer syntax checks ==="
python3 - "${REPO_ROOT}/.github/workflows" <<'PY'
import os, sys, yaml
wdir = sys.argv[1]
count = 0
for fn in sorted(os.listdir(wdir)):
    if fn.endswith((".yml", ".yaml")):
        doc = yaml.safe_load(open(os.path.join(wdir, fn), encoding="utf-8"))
        assert isinstance(doc, dict) and "jobs" in doc
        count += 1
print(f"[PASS] {count} GitHub Actions workflow YAML file(s) parsed cleanly")
PY
# `irm ... | iex` reads a byte order mark or a non-ASCII character as code, so allow neither.
if LC_ALL=C grep -qP '[^\x00-\x7F]' "${REPO_ROOT}/install.ps1"; then
    echo "[FAIL] install.ps1 must be plain ASCII without a byte order mark" >&2
    exit 1
fi
if command -v pwsh >/dev/null 2>&1; then
    PS1="${REPO_ROOT}/install.ps1" pwsh -NoProfile -NonInteractive -Command '$ErrorActionPreference = "Stop"; [void][scriptblock]::Create([IO.File]::ReadAllText($env:PS1))' ||
        { echo "[FAIL] install.ps1 does not parse" >&2; exit 1; }
    echo "[PASS] install.ps1 parses in PowerShell"
fi
bash -n "${REPO_ROOT}/install.sh"
bash -n "${REPO_ROOT}/scripts/validate-public-repo.sh"
echo "[PASS] install.sh and validate-public-repo.sh passed bash -n"

echo "=== [4/5] Stage _site/ & run live loopback HTTP smoke test ==="
STAGE="${TMP_DIR}/_site"
mkdir -p "${STAGE}"
cp -R "${REPO_ROOT}/site/"* "${STAGE}/"
cp -R "${REPO_ROOT}/config" "${STAGE}/config"
cp -R "${REPO_ROOT}/channels" "${STAGE}/channels"
cp -R "${REPO_ROOT}/schema" "${STAGE}/schema"
cp -R "${REPO_ROOT}/releases" "${STAGE}/releases"
cp "${REPO_ROOT}/install.sh" "${STAGE}/install.sh"
cp "${REPO_ROOT}/install.ps1" "${STAGE}/install.ps1"
cp "${REPO_ROOT}/SECURITY.md" "${STAGE}/SECURITY.md"
cp "${REPO_ROOT}/LICENSE" "${STAGE}/LICENSE"
cp "${REPO_ROOT}/THIRD_PARTY_LICENSES.md" "${STAGE}/THIRD_PARTY_LICENSES.md"
cp "${REPO_ROOT}/.nojekyll" "${STAGE}/.nojekyll"

PORT="$(python3 -c 'import socket; s=socket.socket(); s.bind(("127.0.0.1",0)); print(s.getsockname()[1]); s.close()')"
python3 -m http.server "${PORT}" --bind 127.0.0.1 --directory "${STAGE}" >/dev/null 2>&1 &
SERVER_PID=$!

for _ in $(seq 1 30); do
    if curl --noproxy '*' -fsS "http://127.0.0.1:${PORT}/" >/dev/null 2>&1; then
        break
    fi
    sleep 0.1
done

for path in \
    "/" \
    "/styles.css" \
    "/app.js" \
    "/favicon.svg" \
    "/releases/latest.json" \
    "/config/runtime-config.json" \
    "/config/runtime-config.json.sig" \
    "/config/images-catalog.json" \
    "/config/images-catalog.json.sig" \
    "/install.sh" \
    "/install.ps1" \
    "/SECURITY.md" \
    "/LICENSE" \
    "/THIRD_PARTY_LICENSES.md"
do
    code="$(curl --noproxy '*' -sS -o /dev/null -w '%{http_code}' "http://127.0.0.1:${PORT}${path}")"
    [ "${code}" = "200" ] || { echo "[FAIL] GET ${path} expected 200, got ${code}" >&2; exit 1; }
done
echo "[PASS] All staged GitHub Pages routes returned HTTP 200"

echo "=== [5/5] Installer dry-run against staged releases/latest.json ==="
bash "${STAGE}/install.sh" --dry-run --releases-url "http://127.0.0.1:${PORT}/releases/latest.json"
echo "[PASS] install.sh --dry-run succeeded cleanly"
