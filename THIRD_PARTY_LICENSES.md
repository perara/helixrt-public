# Third-party licences

## Rust crates in the app

| Crate | License |
| --- | --- |
| `serde`, `serde_core`, `serde_json`, `itoa` | `MIT OR Apache-2.0` |
| `sha2`, `digest`, `block-buffer`, `crypto-common`, `cpufeatures`, `typenum` | `MIT OR Apache-2.0` |
| `generic-array`, `zmij` | `MIT` |
| `getrandom`, `libc`, `cfg-if` | `MIT OR Apache-2.0` |
| `memchr` | `Unlicense OR MIT` |

`proc-macro2`, `quote`, `serde_derive`, `syn` and `unicode-ident` are used while building only. No GPL, AGPL or LGPL crate is linked into the app.

## Kernel and course images

The Linux kernel, the start-up system and the course images are separate programs that run inside a virtual machine. They are not linked into the app. The images are put together from other projects' files, with HelixRT's own settings, and each part keeps its own licence:

- Linux kernel, from Alpine Linux: `GPL-2.0-only` with the syscall exception
- BusyBox: `GPL-2.0-only`
- GCC and its libraries: `GPL-3.0-or-later`, the libraries with the GCC Runtime Library Exception
- Ubuntu packages in the course images: the licences are in `/usr/share/doc` in the image
- IS-110: the .NET SDK, `MIT`. IS-125: Python, `PSF-2.0`, and its packages
