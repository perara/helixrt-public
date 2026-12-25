# Third-Party Licenses & Component Boundaries

HelixRT v3 links only permissive open-source Rust crates into its host binaries and executes guest operating systems and optional server containers strictly across hardware VM / process boundaries.

## Linked Rust Dependencies (Permissive Licenses)

| Crate | Purpose | License |
| --- | --- | --- |
| `libc` | OS syscall & FFI type bindings | `MIT OR Apache-2.0` |
| `serde` | Serialization framework | `MIT OR Apache-2.0` |
| `serde_json` | JSON encoding/decoding | `MIT OR Apache-2.0` |
| `sha2` | SHA-256 cryptographic digest | `MIT OR Apache-2.0` |
| `getrandom` | OS CSPRNG entropy | `MIT OR Apache-2.0` |
| `clap` *(optional `dev-tools` only)* | Developer CLI flag parser | `MIT OR Apache-2.0` |
| `rusqlite` *(optional `sqlite` only)* | Developer telemetry benchmark DB | `MIT` |

> The slim student binary (`helixrt-v3 --no-default-features`) depends only on the first 5 crates above (`libc`, `serde`, `serde_json`, `sha2`, `getrandom`). Zero copyleft (`GPL`/`AGPL`/`LGPL`) Rust crates are linked into host binaries.

## MicroVM & Container Process Boundaries

The following optional external components are **not** linked into proprietary HelixRT v3 host binaries. They run as separate guest MicroVM images or separate OCI containers under their own upstream licenses:

- **Guest Linux kernel & userspace toolchains** (booted inside KVM / WHPX / HVF via standard Linux boot protocols and `virtio-mmio`): Linux kernel (`GPL-2.0-only` with syscall exception), GCC/Clang/Python/Rust toolchains, BusyBox, Wayland compositors, and optional IDE rootfs images.
- **Optional self-hosted infrastructure containers** (`deploy/podman/`, `deploy/k8s/`):
  - **MinIO** (`AGPL-3.0-only` — replaceable with AWS S3, Cloudflare R2, or any S3-compatible store)
  - **Dex IdP** (`Apache-2.0` — replaceable with Feide, Microsoft Entra, Google Workspace, or Keycloak)
  - **Caddy** (`Apache-2.0`)
