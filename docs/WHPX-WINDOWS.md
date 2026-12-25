# Windows Setup — Enabling WHPX for HelixRT v3

HelixRT v3 uses **Windows Hypervisor Platform (`WHPX`)** to run hardware-isolated Linux exam MicroVMs natively on Windows 10/11 (`x86_64`) without VirtualBox or QEMU.

## 1. Install HelixRT Studio

```powershell
irm https://perara.github.io/helixrt-public/install.ps1 | iex
```

Or download `helixrt-studio_<version>_windows_x86_64.msi` / `.zip` directly from **`https://github.com/perara/helixrt-public/releases`**.

## 2. Enable Windows Hypervisor Platform (`WHPX`)

If `helixrt-v3 preflight` reports WHPX is disabled, run the bundled `enable-whpx.ps1` script or open **PowerShell as Administrator**:

```powershell
Enable-WindowsOptionalFeature -Online -FeatureName HypervisorPlatform -NoRestart
```

Restart Windows once, then verify:

```powershell
helixrt-v3 preflight
```

## 3. Troubleshooting

- **CPU virtualization disabled**: Enable `Intel VT-x` / `AMD-V` (`SVM`) in BIOS/UEFI firmware settings.
- **No administrator access**: Ask campus IT to pre-enable `HypervisorPlatform` on managed student laptops.
