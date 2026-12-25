# Third-Party Licenses (HelixRT Studio Student Client)

The slim HelixRT Studio desktop client binary links only **5 permissive open-source Rust crates**:

| Crate | Purpose | License |
| --- | --- | --- |
| `libc` | OS syscall & FFI type bindings | `MIT OR Apache-2.0` |
| `serde` | Serialization framework | `MIT OR Apache-2.0` |
| `serde_json` | JSON encoding/decoding | `MIT OR Apache-2.0` |
| `sha2` | SHA-256 cryptographic digest | `MIT OR Apache-2.0` |
| `getrandom` | OS CSPRNG entropy | `MIT OR Apache-2.0` |

## Separate Guest Exam Environment Boundary

Guest Linux kernels and course toolchains booted inside the hardware-isolated MicroVM (Linux KVM / Windows WHPX / macOS Hypervisor.framework) are separate, unmodified operating system images executed across standard hardware virtualization boundaries under their respective upstream licenses (such as `GPL-2.0-only` with the Linux syscall exception).
