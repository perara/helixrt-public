<#
.SYNOPSIS
    HelixRT v3 - Verified Windows x86_64 Installer

.DESCRIPTION
    Downloads the official HelixRT v3 release from GitHub Releases (indexed by
    https://perara.github.io/helixrt-public/releases/latest.json), verifies SHA-256
    integrity strictly before installing, and optionally enables Windows Hypervisor
    Platform (WHPX).

.EXAMPLE
    irm https://perara.github.io/helixrt-public/install.ps1 | iex
#>
[CmdletBinding()]
param(
    [string]$ReleasesUrl = 'https://perara.github.io/helixrt-public/releases/latest.json',
    [string]$Version = '',
    [ValidateSet('auto', 'msi', 'zip')][string]$Method = 'auto',
    [string]$InstallDir = "$env:LOCALAPPDATA\Programs\HelixRT",
    [switch]$EnableWhpx,
    [switch]$DryRun
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

function Write-Info { param([string]$Msg) Write-Host "[helixrt-install] $Msg" }

if ($Method -eq 'auto') { $Method = 'msi' }

Write-Info "Fetching release manifest: $ReleasesUrl"
$Manifest = Invoke-RestMethod -Uri $ReleasesUrl -UseBasicParsing
if ($Manifest.schema_version -ne 'helixrt.public.releases/v1') {
    throw "Unexpected release manifest schema: $($Manifest.schema_version)"
}
if ($Version -and $Manifest.tag -ne $Version -and $Manifest.version -ne $Version.TrimStart('v')) {
    throw "Requested version $Version does not match manifest tag $($Manifest.tag)"
}

$Platform = $Manifest.platforms.'windows-x86_64'
if ($null -eq $Platform) { throw 'No Windows x86_64 artifacts found in manifest.' }

$Artifact = $Platform.artifacts | Where-Object { $_.kind -eq $Method } | Select-Object -First 1
if ($null -eq $Artifact) { throw "No '$Method' package published for Windows x86_64." }

Write-Info "Resolved $($Manifest.tag): $($Artifact.filename) ($($Artifact.kind))"
Write-Info "Download URL: $($Artifact.url)"

if ($DryRun) {
    Write-Info 'Dry run complete - no files downloaded or modified.'
    return
}

$TempDir = Join-Path ([IO.Path]::GetTempPath()) ("helixrt-install-" + [Guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $TempDir | Out-Null

try {
    $PkgPath = Join-Path $TempDir $Artifact.filename
    Invoke-WebRequest -Uri $Artifact.url -OutFile $PkgPath -UseBasicParsing

    $ExpectedSha = $Artifact.sha256
    if ([string]::IsNullOrWhiteSpace($ExpectedSha)) {
        Write-Info 'Fetching SHA256SUMS for integrity verification...'
        $SumsPath = Join-Path $TempDir 'SHA256SUMS'
        Invoke-WebRequest -Uri $Manifest.checksums_url -OutFile $SumsPath -UseBasicParsing
        foreach ($line in (Get-Content -LiteralPath $SumsPath)) {
            if ($line -match '^([0-9a-fA-F]{64})\s+\*?(.+)$') {
                if ($Matches[2].Trim() -eq $Artifact.filename) {
                    $ExpectedSha = $Matches[1].ToLowerInvariant()
                    break
                }
            }
        }
    }
    if ([string]::IsNullOrWhiteSpace($ExpectedSha)) {
        throw "Build '$($Artifact.filename)' is not yet published in $($Manifest.tag) SHA256SUMS. Check https://perara.github.io/helixrt-public/ for available platforms."
    }

    $ActualSha = (Get-FileHash -LiteralPath $PkgPath -Algorithm SHA256).Hash.ToLowerInvariant()
    if ($ActualSha -ne $ExpectedSha.ToLowerInvariant()) {
        throw "SHA-256 mismatch for $($Artifact.filename): expected $ExpectedSha, got $ActualSha"
    }
    Write-Info "SHA-256 verified ($ActualSha)"

    if ($Artifact.kind -eq 'msi') {
        Write-Info "Installing $($Artifact.filename)..."
        $Msi = Start-Process msiexec.exe -ArgumentList "/i `"$PkgPath`" /passive" -Wait -PassThru
        # 3010 = installed, restart required
        if ($Msi.ExitCode -notin 0, 3010) { throw "Installation failed (msiexec exit code $($Msi.ExitCode))." }
        Write-Info 'Installed HelixRT Studio. Open it from the Start Menu.'
    } else {
        New-Item -ItemType Directory -Path $InstallDir -Force | Out-Null
        Expand-Archive -LiteralPath $PkgPath -DestinationPath $InstallDir -Force
        Write-Info "Extracted portable bundle to $InstallDir"
    }

    # HelixRT fetches and hands in assignments with Git.
    if (-not (Get-Command git -ErrorAction SilentlyContinue)) {
        Write-Info 'Git is missing. Install it before you open an assignment: winget install --id Git.Git -e'
    }

    # The VM cannot start without Windows Hypervisor Platform.
    $WhpxScript = Get-ChildItem -Path $InstallDir, "$env:ProgramFiles\HelixRT*" -Filter 'enable-whpx.ps1' -Recurse -File -ErrorAction SilentlyContinue |
        Select-Object -First 1 -ExpandProperty FullName
    if ($WhpxScript) {
        $WhpxCommand = "powershell -NoProfile -ExecutionPolicy Bypass -File `"$WhpxScript`""
        if ($EnableWhpx) {
            Start-Process powershell.exe -ArgumentList "-NoProfile -ExecutionPolicy Bypass -File `"$WhpxScript`"" -Wait
        } else {
            Write-Info "Next, turn on Windows Hypervisor Platform (asks for administrator, then restart): $WhpxCommand"
        }
    }
} finally {
    Remove-Item -LiteralPath $TempDir -Recurse -Force -ErrorAction SilentlyContinue
}
