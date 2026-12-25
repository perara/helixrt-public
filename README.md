# helixrt-public — Official Public Distribution, Releases & Landing Page

Official **public** distribution repository for **HelixRT v3** (source code is maintained privately in `perara/helixrt`):

1. **GitHub Pages Landing Page & Student Download Portal** (`https://perara.github.io/helixrt-public/`)
   - Zero-CDN, WCAG 2.1 AA download portal (`site/`) with OS auto-detection (Linux, Windows, macOS, Containers), live MicroVM catalog hydration, deployment quickstarts, and cryptographic verification tools.
   - Verified one-line installers:
     - **Linux & macOS:** `curl -fsSL https://perara.github.io/helixrt-public/install.sh | bash`
     - **Windows (PowerShell):** `irm https://perara.github.io/helixrt-public/install.ps1 | iex`
2. **Public Binary Releases** (`https://github.com/perara/helixrt-public/releases`)
   - Compiled installers (`.deb`, portable `.tar.gz`, `.msi`/`.zip`, `.dmg`/`.tar.gz`, standalone `helixrt-edge-gateway`), unified `SHA256SUMS`, and `releases-latest.json` index.
   - Automatically updated via `.github/workflows/sync-release.yml` and republished to GitHub Pages via `.github/workflows/pages.yml`.
3. **Ed25519-Signed Dynamic Runtime Config & S3 MicroVM Image Catalog**
   - `config/runtime-config.json` + `.sig` (`helixrt.public.runtime/v1`)
   - `config/images-catalog.json` + `.sig` (`helixrt.public.images/v1`)
   - `channels/stable.json` & `channels/exam-lockdown.json` + `.sig`
   - `schema/`: JSON Schemas (`runtime-config.schema.json`, `releases.schema.json`)

## Pinned Ed25519 Root Public Key

```text
0dd8af81fb105e2f60410f3909c492e09c084755216840a421bd2c42918b6678
```

## Licensing

Copyright © 2026 Per-Arne Andersen. All rights reserved. Free for students, personal non-commercial learning, local evaluation, and author-authorized deployments. Institutional production deployments, SaaS/managed hosting, and commercial redistribution require a written commercial license. See [LICENSE](LICENSE) and [THIRD_PARTY_LICENSES.md](THIRD_PARTY_LICENSES.md).

## Security & Local Validation

- See [SECURITY.md](SECURITY.md) for reporting vulnerabilities and verifying downloads.
- See [docs/WHPX-WINDOWS.md](docs/WHPX-WINDOWS.md) for Windows Hypervisor Platform setup.
- Validate locally: `./scripts/validate-public-repo.sh`

> **Security rule:** Never commit secret S3 keys, PATs, or signing seeds to `helixrt-public`.
