# Security Policy — HelixRT v3

## Reporting a Vulnerability

Please report security issues privately via GitHub Security Advisories on **`https://github.com/perara/helixrt-public/security/advisories`** rather than opening a public issue. Include:
- Affected component (`helixrt-v3` client, `helixrt-edge-gateway`, `iteron`, guest MicroVM image, or installer)
- OS, architecture, and version
- Steps to reproduce or proof-of-concept

## Pinned Ed25519 Manifest Root Key

Official `helixrt-public` runtime configs, channel overrides, and MicroVM catalogs are signed with:

```text
0dd8af81fb105e2f60410f3909c492e09c084755216840a421bd2c42918b6678
```

## Verifying Release Binaries

Every release published at **`https://github.com/perara/helixrt-public/releases`** includes a unified `SHA256SUMS` file:

```bash
# Linux
sha256sum -c SHA256SUMS

# macOS
shasum -a 256 -c SHA256SUMS
```

```powershell
# Windows (PowerShell)
Get-Content SHA256SUMS | ForEach-Object {
  $expected, $file = $_ -split '  ', 2
  $actual = (Get-FileHash $file -Algorithm SHA256).Hash.ToLowerInvariant()
  if ($actual -ne $expected) { throw "SHA256 mismatch for $file" }
  Write-Host "OK: $file"
}
```
