# helixrt-public — HelixRT Studio Student Downloads & Config

Official **public** download site for the **HelixRT Studio student desktop application** (Linux, Windows, and macOS) and its Ed25519-signed configuration manifests.

1. **Student Download Portal (GitHub Pages)**: **`https://perara.github.io/helixrt-public/`**
   - OS auto-detection (Linux, Windows, macOS), pre-flight instructions, exam environment catalog, and download verification.
   - Verified one-line installers:
     - **Linux & macOS:** `curl -fsSL https://perara.github.io/helixrt-public/install.sh | bash`
     - **Windows (PowerShell):** `irm https://perara.github.io/helixrt-public/install.ps1 | iex`
2. **Student Client Releases**: **`https://github.com/perara/helixrt-public/releases`**
   - Compiled HelixRT Studio installers (`.deb`, portable `.tar.gz`, `.msi`/`.zip`, `.dmg`/`.tar.gz`) and unified `SHA256SUMS`.
3. **Signed Client Configuration**:
   - `config/runtime-config.json` + `.sig` (`helixrt.public.runtime/v1`)
   - `config/images-catalog.json` + `.sig` (`helixrt.public.images/v1`)
   - `channels/stable.json` & `channels/exam-lockdown.json` + `.sig`
   - `releases/latest.json` (`helixrt.public.releases/v1`)

## Pinned Ed25519 Root Public Key

```text
0dd8af81fb105e2f60410f3909c492e09c084755216840a421bd2c42918b6678
```

## Licensing & Support

Copyright © 2026 Per-Arne Andersen. Free for students, personal non-commercial learning, and author-authorized deployments. Institutional and commercial use requires a separate written license. See [LICENSE](LICENSE) and [THIRD_PARTY_LICENSES.md](THIRD_PARTY_LICENSES.md).

- Windows setup: [docs/WHPX-WINDOWS.md](docs/WHPX-WINDOWS.md)
- Security & verification: [SECURITY.md](SECURITY.md)
- Local validation: `./scripts/validate-public-repo.sh`
