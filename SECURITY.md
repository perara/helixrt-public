# Security Policy — HelixRT Studio

## Reporting a Vulnerability

Please report security issues privately via GitHub Security Advisories on **`https://github.com/perara/helixrt-public/security/advisories`** rather than opening a public issue. Include:
- Affected HelixRT Studio version, operating system, and architecture
- Steps to reproduce or minimal proof-of-concept

## Pinned Ed25519 Manifest Root Key

Official `helixrt-public` client runtime configs, channel overrides, and exam environment catalogs are signed with:

```text
032a1fd0cccd7796cb68f0384810b6c2defabb8f03786c78301ec00ed08fc05c
```

## Verifying Student Client Downloads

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
