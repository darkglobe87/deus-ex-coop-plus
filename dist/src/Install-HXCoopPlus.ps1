# Installs HX 0.9.89.4 (downloaded from its official build server), HXFix,
# HXCoop (Steam P2P relay), the modernized HX.exe launcher (D3D11 + widescreen +
# optional SDL3 gamepad support), and the optional client-only HXController.u
# package into a Deus Ex: Game of the Year Edition folder.
#
# Usage:
#   powershell -NoProfile -ExecutionPolicy Bypass -File Install-HXCoopPlus.ps1
#   powershell -NoProfile -ExecutionPolicy Bypass -File Install-HXCoopPlus.ps1 -DeusEx "C:\Deus Ex"
#   powershell -NoProfile -ExecutionPolicy Bypass -File Install-HXCoopPlus.ps1 -NoShortcut -SkipController
param(
    [string]$DeusEx = "",
    [switch]$NoShortcut,
    [switch]$SkipController
)

$ErrorActionPreference = "Stop"
$ProgressPreference = "SilentlyContinue"

$here  = Split-Path -Parent $MyInvocation.MyCommand.Path
$hxUrl = "https://builds.hx.hanfling.de/testing/HX-0.9.89.4.zip"
$hxSha = "95FE3B1FCAE3A834601B4FCDF5A6CA393AAB1452F6165E82F345BD77769C3D5A"

function Find-DeusEx {
    $candidates = @(
        "${env:ProgramFiles(x86)}\Steam\steamapps\common\Deus Ex",
        "$env:ProgramFiles\Steam\steamapps\common\Deus Ex",
        "${env:ProgramFiles(x86)}\GOG Galaxy\Games\Deus Ex",
        "C:\GOG Games\Deus Ex GOTY",
        "C:\GOG Games\Deus Ex",
        "C:\Deus Ex"
    )
    $vdf = "${env:ProgramFiles(x86)}\Steam\steamapps\libraryfolders.vdf"
    if (Test-Path $vdf) {
        foreach ($m in [regex]::Matches((Get-Content $vdf -Raw), '"path"\s+"([^"]+)"')) {
            $candidates += (Join-Path ($m.Groups[1].Value -replace '\\\\', '\') "steamapps\common\Deus Ex")
        }
    }
    return $candidates | Where-Object { Test-Path (Join-Path $_ "System\DeusEx.u") } | Select-Object -First 1
}

if ($DeusEx -eq "") { $DeusEx = Find-DeusEx }
if (-not $DeusEx) {
    $DeusEx = Read-Host "Deus Ex not found. Paste the folder that contains the System folder"
}
$DeusEx = $DeusEx.Trim().Trim('"')
$sys = Join-Path $DeusEx "System"
if (-not (Test-Path (Join-Path $sys "DeusEx.u"))) {
    throw "No Deus Ex: GOTY installation found at '$DeusEx' (missing System\DeusEx.u)."
}

Write-Host "Installing Deus Ex Co-op Plus into: $DeusEx"
Write-Host ""

# 1. Stock HX 0.9.89.4 (downloaded from Hanfling's build server unless already present).
if (-not (Test-Path (Join-Path $sys "HX.u"))) {
    $zip = Join-Path $here "HX-0.9.89.4.zip"
    if (-not (Test-Path $zip)) {
        Write-Host "[1/6] Downloading HX 0.9.89.4 from $hxUrl ..."
        [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
        Invoke-WebRequest -Uri $hxUrl -OutFile $zip -UseBasicParsing
    } else {
        Write-Host "[1/6] Using local HX-0.9.89.4.zip ..."
    }
    $actualSha = (Get-FileHash $zip -Algorithm SHA256).Hash
    if ($actualSha -ne $hxSha) {
        throw "HX-0.9.89.4.zip failed SHA-256 verification (got $actualSha). Delete it and re-run."
    }
    $tmp = Join-Path $env:TEMP "hx-install-$PID"
    if (Test-Path $tmp) { Remove-Item $tmp -Recurse -Force }
    Expand-Archive $zip $tmp -Force
    Copy-Item (Join-Path $tmp "System\*") $sys -Force
    New-Item -ItemType Directory -Force (Join-Path $DeusEx "Help\HX") | Out-Null
    Copy-Item (Join-Path $tmp "Help\HX\*") (Join-Path $DeusEx "Help\HX") -Force
    Remove-Item $tmp -Recurse -Force
    Write-Host "      Installed HX 0.9.89.4."
} else {
    Write-Host "[1/6] HX 0.9.89.4 is already installed (HX.u left untouched)."
}

# 2. HXFix (co-op fixes + allows optional client-side HXController UI without disconnecting).
Write-Host "[2/6] Installing HXFix.u and HXFix.int ..."
Copy-Item (Join-Path $here "System\HXFix.u"), (Join-Path $here "System\HXFix.int") $sys -Force

$enc = [System.Text.Encoding]::GetEncoding(28591)
foreach ($name in @("HXDefault.ini", "HX.ini")) {
    $ini = Join-Path $sys $name
    if (-not (Test-Path $ini)) { continue }
    $lines = [System.IO.File]::ReadAllLines($ini, $enc)
    $out = New-Object System.Collections.Generic.List[string]
    foreach ($l in $lines) {
        if ($l -match '^(ServerPackages|EditPackages)=HXFix\s*$') { continue }
        # Ensure HXController is NEVER in ServerPackages (strictly optional client-only).
        if ($l -match '^ServerPackages=HXController\s*$') { continue }
        if ($l -match '^ServerActors=HX\.HXUdpServerQuery\s*$') {
            $l = 'ServerActors=HXFix.HXFixUdpServerQuery'
        }
        $out.Add($l)
        if ($l -match '^ServerPackages=HX\s*$') { $out.Add('ServerPackages=HXFix') }
        if ($l -match '^EditPackages=HX\s*$')   { $out.Add('EditPackages=HXFix') }
    }
    [System.IO.File]::WriteAllLines($ini, $out, $enc)
}

# 3. Modernized HX.exe launcher + SDL3.dll (backs up stock HX.exe once to HX_orig.exe).
Write-Host "[3/6] Installing modernized HX.exe launcher and SDL3.dll ..."
$stockHx = Join-Path $sys "HX.exe"
$origHx  = Join-Path $sys "HX_orig.exe"
if ((Test-Path $stockHx) -and -not (Test-Path $origHx)) {
    Copy-Item $stockHx $origHx -Force
    Write-Host "      Backed up original HX.exe -> HX_orig.exe"
}
Copy-Item (Join-Path $here "System\HX.exe"), (Join-Path $here "System\SDL3.dll") $sys -Force
$sdlLic = Join-Path $here "THIRD_PARTY_LICENSES\LICENSE-SDL3-zlib.txt"
if (Test-Path $sdlLic) {
    Copy-Item $sdlLic (Join-Path $sys "LICENSE-SDL3.txt") -Force
}

# 4. Optional client-only HXController.u (disabled by default; KB+M unaffected).
$ctrlSrc = Join-Path $here "System\HXController.u"
if (-not $SkipController -and (Test-Path $ctrlSrc)) {
    Write-Host "[4/6] Installing optional client-only HXController.u (off by default) ..."
    Copy-Item $ctrlSrc $sys -Force
} else {
    Write-Host "[4/6] Skipping HXController.u."
}

# 5. HXCoop (Steam relay) + batch launchers.
Write-Host "[5/6] Installing HXCoop and launcher scripts ..."
$coop = Join-Path $sys "HXCoop"
New-Item -ItemType Directory -Force $coop | Out-Null
Copy-Item (Join-Path $here "HXCoop\*") $coop -Force

foreach ($bat in @(
    "Play Co-op (Steam).bat",
    "Host Co-op (IP).bat",
    "Join Co-op (IP).bat",
    "Continue Co-op (IP).bat",
    "Configure Video & Controller.bat"
)) {
    $srcBat = Join-Path $here $bat
    if (Test-Path $srcBat) {
        Copy-Item $srcBat $sys -Force
    }
}

# 6. Desktop shortcut to HXCoop.exe (1=Host, 2=Join, 3=Continue, 4=Video/Controller Settings).
if (-not $NoShortcut) {
    try {
        $lnk = Join-Path ([Environment]::GetFolderPath("Desktop")) "Deus Ex Co-op.lnk"
        $s = (New-Object -ComObject WScript.Shell).CreateShortcut($lnk)
        $s.TargetPath = Join-Path $coop "HXCoop.exe"
        $s.WorkingDirectory = $coop
        $s.Description = "Deus Ex Co-op Plus (HX + HXFix + Modern Renderer + Optional Controller)"
        $s.Save()
        Write-Host "[6/6] Added 'Deus Ex Co-op' shortcut to your Desktop."
    } catch {
        Write-Host "[6/6] Could not create Desktop shortcut (you can launch System\HXCoop\HXCoop.exe directly)."
    }
} else {
    Write-Host "[6/6] Skipped Desktop shortcut (-NoShortcut)."
}

# Post-install checks & guidance
Write-Host ""
Write-Host "================================================================"
Write-Host "Installation complete!"
Write-Host "================================================================"

if (-not (Test-Path (Join-Path $coop "steam_api.dll"))) {
    Write-Host ""
    Write-Host "[NOTE] steam_api.dll was not included in this package." -ForegroundColor Yellow
    Write-Host "       For Steam P2P play (HXCoop.exe), place 32-bit steam_api.dll into:"
    Write-Host "       $coop\steam_api.dll"
    Write-Host "       (Or use the IP fallback .bat files in $sys without Steam.)"
}

$hasD3D11 = Test-Path (Join-Path $sys "d3d11drv.dll")
$sysWow = Join-Path $env:WINDIR "SysWOW64"
$hasVc2010 = (Test-Path (Join-Path $sysWow "MSVCR100.dll")) -and (Test-Path (Join-Path $sysWow "MSVCP100.dll"))

if ($hasD3D11 -and -not $hasVc2010) {
    Write-Host ""
    Write-Host "[TIP] Direct3D 11 renderer (d3d11drv.dll) detected, but 32-bit Visual C++ 2010" -ForegroundColor Yellow
    Write-Host "      runtime (MSVCR100.dll / MSVCP100.dll) is missing. D3D11 will fail to load"
    Write-Host "      until you install it:"
    Write-Host "        winget install Microsoft.VCRedist.2010.x86"
} elseif (-not $hasD3D11) {
    Write-Host ""
    Write-Host "[TIP] Want Direct3D 11 rendering? Download darknovismc's D3D11Drv renderer"
    Write-Host "      (DX11 Renderer for Unreal Engine 1) and extract its Deus Ex files into:"
    Write-Host "      $sys"
    if (-not $hasVc2010) {
        Write-Host "      Also install 32-bit VC++ 2010 runtime: winget install Microsoft.VCRedist.2010.x86"
    }
}

Write-Host ""
Write-Host "How to play:"
Write-Host "  Start Steam, then double-click 'Deus Ex Co-op' on your Desktop:"
Write-Host "    1 = Host a new co-op game (Liberty Island)"
Write-Host "    2 = Join a Steam friend who is hosting"
Write-Host "    3 = Continue your saved co-op campaign"
Write-Host "    4 = Video, Renderer & Controller settings (enable/disable gamepad, D3D11, FOV)"
Write-Host ""
Write-Host "  Controller support is 100% optional: keyboard+mouse and controller players"
Write-Host "  can play together in the exact same co-op session!"
