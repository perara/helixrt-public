# Windows Setup — Enabling WHPX for HelixRT v3

HelixRT v3 uses **Windows Hypervisor Platform (`WHPX`)** to run hardware-isolated Linux exam MicroVMs natively on Windows 10/11 (`x86_64`) without VirtualBox or QEMU.

## 1. Install HelixRT Studio

```powershell
irm https://perara.github.io/helixrt-public/install.ps1 | iex
```

Or download `helixrt-studio_<version>_windows_x86_64.msi` / `.zip` directly from **`https://github.com/perara/helixrt-public/releases`**.

## 2. Enable Windows Hypervisor Platform (`WHPX`)

Run the bundled `enable-whpx.ps1` script (the installer prints the exact command), or open **PowerShell as Administrator**:

```powershell
Enable-WindowsOptionalFeature -Online -FeatureName HypervisorPlatform -NoRestart
```

Restart Windows once, then open HelixRT Studio from the Start Menu.

## 3. Troubleshooting

- **CPU virtualization disabled**: Enable `Intel VT-x` / `AMD-V` (`SVM`) in BIOS/UEFI firmware settings.
- **No administrator access**: Ask campus IT to pre-enable `HypervisorPlatform` on managed student laptops.
