# helixrt-public — HelixRT Studio Student Downloads & Config

Official **public** download site for the **HelixRT Studio student desktop application** (Linux, Windows, and macOS) and its Ed25519-signed configuration manifests. The installers themselves are checked with SHA-256 checksums, not a signature.

1. **Student Download Portal (GitHub Pages)**: **`https://perara.github.io/helixrt-public/`**
   - OS auto-detection (Linux, Windows, macOS), setup instructions, course image catalog, and download verification.
   - Verified one-line installers:
     - **Linux & macOS:** `curl -fsSL https://perara.github.io/helixrt-public/install.sh | bash`
     - **Windows (PowerShell):** `irm https://perara.github.io/helixrt-public/install.ps1 | iex`
2. **Student Client Releases**: **`https://github.com/perara/helixrt-public/releases`**
   - Compiled HelixRT Studio installers (`.deb`, portable `.tar.gz`, `.msi`/`.zip`, `.dmg`/`.tar.gz`) and unified `SHA256SUMS`, listed in `releases/latest.json` (not signed).
3. **Signed Client Configuration**:
   - `config/runtime-config.json` + `.sig` (`helixrt.public.runtime/v1`)
   - `config/images-catalog.json` + `.sig` (`helixrt.public.images/v1`)
   - `channels/stable.json` & `channels/exam-lockdown.json` + `.sig`

## Installers and VM images

Use [the latest desktop release](https://github.com/perara/helixrt-public/releases/latest) for the app.
The installers and the download page read [the current release manifest](releases/latest.json).

HelixRT downloads VM files from the [signed image catalog](config/images-catalog.json).
Starting with [images-2026123113](https://github.com/perara/helixrt-public/releases/tag/images-2026123113),
each image release has its own `images-<catalog_revision>` tag. Older releases keep their original
files so clients with a cached catalog can still download them.

For installer releases through `v2026.12.29.0512`, use the assets on the release page.
The repository snapshot at an older tag can contain the previous installer manifest.
The original `v0.3.0` manifest also lists a different filename for the
[Linux ARM64 portable package](https://github.com/perara/helixrt-public/releases/download/v0.3.0/helixrt-studio_0.3.0_linux_aarch64.tar.gz).

## Current release v2026.12.31.1557

See the [download page](https://perara.github.io/helixrt-public/) for platform limitations. Intel Mac course environments remain unsupported.

## Status of 2026.12.29.0512

- No ITERON course server exists yet, so students cannot sign in, fetch assignments or hand in work.
- Tested against a test server on Linux (x86_64).
- Apple Silicon Mac and Windows 11 with an AMD processor: the version from 27 December was tested there. This one is built, but not run there yet.
- Windows with an Intel processor, and ARM64 Linux: built, but not run on real computers.
- Intel Mac: not ready. We expect that the course environment does not start there.
- [Git](https://git-scm.com/downloads) must be installed. HelixRT uses it to fetch and hand in assignments.
- The apps are not signed by Apple or Microsoft.

## Uninstall

Hand in your work first. Removing the app does not remove work that is saved on the computer.

- **Windows:** Settings, Apps, Installed apps, HelixRT, Uninstall. For the portable version, delete `%LOCALAPPDATA%\Programs\HelixRT`. Do not delete `%LOCALAPPDATA%\HelixRT`: work you have not handed in is stored there.
- **Mac:** move HelixRT Studio from Applications to the Trash.
- **Linux:** `sudo apt remove helixrt-studio`, or delete `~/.local/bin/helixrt-v3` if you used the portable version.

## Pinned Ed25519 Root Public Key

```text
032a1fd0cccd7796cb68f0384810b6c2defabb8f03786c78301ec00ed08fc05c
```

## Licensing & Support

Copyright © 2026 Per-Arne Andersen. Free for students, personal non-commercial learning, and author-authorized deployments. Institutional and commercial use requires a separate written license. See [LICENSE](LICENSE) and [THIRD_PARTY_LICENSES.md](THIRD_PARTY_LICENSES.md).

- Windows setup: [docs/WHPX-WINDOWS.md](docs/WHPX-WINDOWS.md)
- Security & verification: [SECURITY.md](SECURITY.md)
- Local validation: `./scripts/validate-public-repo.sh`
