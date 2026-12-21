<#
.SYNOPSIS
  Build GridCraft TLD (Windows x64) and its per-user installer.

.DESCRIPTION
  Produces dist\tld\GridCraft-TLD-Setup-<version>-tld<N>.exe (Inno Setup 6, no admin rights,
  installs to %LOCALAPPDATA%\Programs\GridCraft-TLD) and prints its SHA-256.

  Needs: Rust (MSVC host), VS 2022 Build Tools (C++ workload + Windows SDK), Inno Setup 6, and a
  storytold/craft-fonts checkout at the commit pinned in .github/workflows/release.yml
  ($env:CRAFT_FONTS_DIR, default ..\craft-fonts next to this repository).

  Windows quirk: craft-pdf calls an API that exists only in craft-libs' vendored hayro crates, so
  the build applies [patch.crates-io] from a cargo --config file written to target\tld\. Cargo.toml
  is never edited and Cargo.lock is restored afterwards: never commit either change.

.EXAMPLE
  powershell -ExecutionPolicy Bypass -File packaging\windows-tld\build-tld.ps1 -TldRelease 1
  powershell -ExecutionPolicy Bypass -File packaging\windows-tld\build-tld.ps1 -TldRelease 1 -SkipBuild
#>
param(
  [ValidateRange(1, 65535)] [int] $TldRelease = 1,
  [switch] $SkipBuild
)
$ErrorActionPreference = 'Stop'
$Root = (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path
$CargoBin = Join-Path $env:USERPROFILE '.cargo\bin'
if (Test-Path $CargoBin) { $env:Path = "$CargoBin;$env:Path" }

function Invoke-Native([string] $What, [scriptblock] $Block) {
  Write-Output "==> $What"
  & $Block
  if ($LASTEXITCODE -ne 0) { throw "$What failed with exit code $LASTEXITCODE" }
}
function Write-Utf8NoBom([string] $Path, [string] $Text) {
  [IO.File]::WriteAllText($Path, $Text, (New-Object Text.UTF8Encoding($false)))
}

# ---- versions ------------------------------------------------------------------------------------
$Version = $null
$inPkg = $false
foreach ($line in Get-Content (Join-Path $Root 'Cargo.toml')) {
  if ($line -match '^\s*\[') { $inPkg = ($line.Trim() -eq '[workspace.package]'); continue }
  if ($inPkg -and $line -match '^\s*version\s*=\s*"([^"]+)"') { $Version = $Matches[1]; break }
}
if (-not $Version) { throw 'could not read [workspace.package] version from Cargo.toml' }
$Base = ($Version -split '-')[0]
$AppVersion = "$Base-tld$TldRelease"
$NumVersion = "$Base.$TldRelease"
$Sha = (git -C $Root rev-parse HEAD).Trim()
$Branch = (git -C $Root rev-parse --abbrev-ref HEAD).Trim()
$Dirty = [bool](git -C $Root status --porcelain --untracked-files=no -- . ':!Cargo.lock')
Write-Output "GridCraft TLD $AppVersion from $Branch $($Sha.Substring(0, 8))$(if ($Dirty) { ' (uncommitted changes)' })"

# ---- craft-fonts ---------------------------------------------------------------------------------
$FontsDir = if ($env:CRAFT_FONTS_DIR) { $env:CRAFT_FONTS_DIR } else { Join-Path (Split-Path $Root -Parent) 'craft-fonts' }
if (-not (Test-Path (Join-Path $FontsDir 'fonts\manifest.txt'))) { throw "craft-fonts checkout not found: $FontsDir" }
$FontsDir = (Resolve-Path $FontsDir).Path
$PinnedFonts = (Select-String -Path (Join-Path $Root '.github\workflows\release.yml') -Pattern 'craft-fonts-ref:\s*([0-9a-f]{40})' | Select-Object -First 1).Matches[0].Groups[1].Value
$FontsHead = (git -C $FontsDir rev-parse HEAD).Trim()
if ($PinnedFonts -and $FontsHead -ne $PinnedFonts) { throw "craft-fonts is at $FontsHead, release.yml pins $PinnedFonts" }

$Target = 'x86_64-pc-windows-msvc'
$TargetDir = if ($env:CARGO_TARGET_DIR) { $env:CARGO_TARGET_DIR } else { Join-Path $Root 'target' }
$Work = Join-Path $TargetDir 'tld'
$Dist = Join-Path $Root 'dist\tld'
New-Item -ItemType Directory -Force -Path $Work, $Dist | Out-Null

# ---- build ---------------------------------------------------------------------------------------
if (-not $SkipBuild) {
  Push-Location $Root
  $LockPath = Join-Path $Root 'Cargo.lock'
  $LockBackup = Join-Path $Work 'Cargo.lock.orig'
  Copy-Item -LiteralPath $LockPath -Destination $LockBackup -Force
  try {
    Invoke-Native 'cargo fetch' { cargo fetch --locked }
    $rev = (Select-String -Path (Join-Path $Root 'Cargo.toml') -Pattern 'storytold/craft-libs", rev = "([0-9a-f]+)"' | Select-Object -First 1).Matches[0].Groups[1].Value
    $CargoHome = if ($env:CARGO_HOME) { $env:CARGO_HOME } else { Join-Path $env:USERPROFILE '.cargo' }
    $Checkout = Get-ChildItem (Join-Path $CargoHome 'git\checkouts') -Directory -Filter 'craft-libs-*' |
      ForEach-Object { Join-Path $_.FullName $rev.Substring(0, 7) } | Where-Object { Test-Path $_ } | Select-Object -First 1
    if (-not $Checkout) { throw "craft-libs checkout $rev not found under $CargoHome\git\checkouts" }
    $patch = "[patch.crates-io]`n"
    foreach ($crate in 'hayro', 'hayro-interpret', 'hayro-syntax', 'hayro-jbig2', 'hayro-cmap', 'hayro-postscript') {
      $p = (Join-Path $Checkout "vendor\$crate") -replace '\\', '/'
      if (-not (Test-Path $p)) { throw "vendored crate missing: $p" }
      $patch += "$crate = { path = '$p' }`n"
    }
    $PatchFile = Join-Path $Work 'hayro-patch.toml'
    Write-Utf8NoBom $PatchFile $patch

    $env:CRAFT_FONTS_DIR = $FontsDir
    $env:CRAFT_FONTS_REQUIRED = '1'
    $env:GRIDCRAFT_REQUIRE_WINRES = '1'
    $env:GRIDCRAFT_BUILD_SHA = $Sha
    $env:GRIDCRAFT_BUILD_DATE = (Get-Date).ToUniversalTime().ToString('yyyy-MM-dd')
    # Static CRT: no Visual C++ redistributable on the employees' PCs (same as the official MSI).
    $env:CARGO_TARGET_X86_64_PC_WINDOWS_MSVC_RUSTFLAGS = '-C target-feature=+crt-static'
    Invoke-Native "cargo build ($Target)" { cargo build --release -p gridcraft -p gridcraft-cli --target $Target --config $PatchFile }
  } finally {
    Copy-Item -LiteralPath $LockBackup -Destination $LockPath -Force
    Pop-Location
  }
}

# ---- check the binaries ------------------------------------------------------------------------
$Bin = Join-Path $TargetDir "$Target\release"
function Get-PeHeader([string] $Path) {
  $bytes = [IO.File]::ReadAllBytes($Path)
  $pe = [BitConverter]::ToInt32($bytes, 0x3C)
  @{ Machine = [BitConverter]::ToUInt16($bytes, $pe + 4); Subsystem = [BitConverter]::ToUInt16($bytes, $pe + 0x5C) }
}
foreach ($check in @(@('gridcraft.exe', 2), @('gridcraft-cli.exe', 3))) {
  $h = Get-PeHeader (Join-Path $Bin $check[0])
  if ($h.Machine -ne 0x8664) { throw "$($check[0]) is not x64" }
  if ($h.Subsystem -ne $check[1]) { throw "$($check[0]) has PE subsystem $($h.Subsystem), expected $($check[1])" }
}
Invoke-Native 'gridcraft-cli --version' { & (Join-Path $Bin 'gridcraft-cli.exe') --version }

# ---- stage ---------------------------------------------------------------------------------------
$Stage = Join-Path $Work 'stage'
Remove-Item -Recurse -Force $Stage -ErrorAction SilentlyContinue
$Licences = Join-Path $Stage 'licences'
New-Item -ItemType Directory -Force -Path $Licences | Out-Null
Copy-Item (Join-Path $Bin 'gridcraft.exe'), (Join-Path $Bin 'gridcraft-cli.exe') $Stage
Copy-Item (Join-Path $PSScriptRoot 'README-TLD.txt') $Stage
foreach ($f in 'LICENSE-APACHE', 'LICENSE-MIT', 'NOTICE', 'ATTRIBUTION.md') { Copy-Item (Join-Path $Root $f) $Licences }
foreach ($ofl in Get-ChildItem -Path (Join-Path $FontsDir 'fonts\*\OFL.txt') -File) {
  Copy-Item -LiteralPath $ofl.FullName -Destination (Join-Path $Licences "OFL-$($ofl.Directory.Name).txt")
}
$info = @(
  "GridCraft TLD $AppVersion",
  "source:      https://github.com/tokyolightingdesign/gridcraft_TLD",
  "branch:      $Branch",
  "commit:      $Sha$(if ($Dirty) { ' (+ uncommitted changes)' })",
  "upstream:    https://github.com/storytold/gridcraft (GridCraft $Version)",
  "craft-fonts: $FontsHead",
  "built:       $((Get-Date).ToString('yyyy-MM-dd HH:mm')) on $env:COMPUTERNAME",
  "rustc:       $((rustc --version).Trim())"
) -join "`r`n"
Write-Utf8NoBom (Join-Path $Stage 'build-info.txt') ($info + "`r`n")

# ---- installer -----------------------------------------------------------------------------------
$Iscc = @(
  (Join-Path $env:LOCALAPPDATA 'Programs\Inno Setup 6\ISCC.exe'),
  (Join-Path ${env:ProgramFiles(x86)} 'Inno Setup 6\ISCC.exe'),
  (Join-Path $env:ProgramFiles 'Inno Setup 6\ISCC.exe')
) | Where-Object { Test-Path $_ } | Select-Object -First 1
if (-not $Iscc) { throw 'Inno Setup 6 (ISCC.exe) not found' }
Invoke-Native 'ISCC' {
  & $Iscc /Qp "/DAppVersion=$AppVersion" "/DNumVersion=$NumVersion" "/DStageDir=$Stage" "/DOutputDir=$Dist" `
    "/DIconFile=$(Join-Path $Root 'assets\app-icon\gridcraft.ico')" "/DSourceCommit=$($Sha.Substring(0, 8))" `
    (Join-Path $PSScriptRoot 'GridCraft-TLD.iss')
}
$Setup = Join-Path $Dist "GridCraft-TLD-Setup-$AppVersion.exe"
$Hash = (Get-FileHash $Setup -Algorithm SHA256).Hash.ToLower()
Write-Utf8NoBom "$Setup.sha256" "$Hash  $(Split-Path $Setup -Leaf)`n"
Get-Item $Setup | Format-Table Name, Length
Write-Output "SHA256 $Hash"
