# Builds the distributable player release zip:
#   dist\build\DeusEx-Coop-Plus-<Version>.zip
#
# By default, packages already-built binaries from the repo (or an optional -BinDir / -GameDir).
# Pass -IncludeSteamApi (and place 32-bit steam_api.dll in steamlink\redist\steam_api.dll)
# to bundle steam_api.dll in the zip; otherwise the zip omits steam_api.dll and the installer
# instructs the user where to place it.
param(
    [string]$Version = "",
    [string]$HxFixU = "",
    [string]$HxControllerU = "",
    [string]$HxExe = "",
    [string]$Sdl3Dll = "",
    [string]$HxCoopExe = "",
    [string]$SteamApiDll = "",
    [switch]$IncludeSteamApi
)

$ErrorActionPreference = "Stop"
$ProgressPreference = "SilentlyContinue"

$root = Split-Path -Parent (Split-Path -Parent $MyInvocation.MyCommand.Path)
if (-not $Version) { $Version = Get-Date -Format "yyyy.MM.dd" }

function Resolve-Artifact([string]$explicit, [string[]]$candidates, [string]$label) {
    if ($explicit) {
        if (-not (Test-Path $explicit)) { throw "Specified $label not found: $explicit" }
        return (Resolve-Path $explicit).Path
    }
    foreach ($c in $candidates) {
        if (Test-Path $c) { return (Resolve-Path $c).Path }
    }
    throw "Could not find $label. Searched:`n  $($candidates -join "`n  ")"
}

$pHxFixU = Resolve-Artifact $HxFixU @(
    (Join-Path $root "HXFix\HXFix.u"),
    (Join-Path $root "..\HXFix.u"),
    "C:\Deus Ex\System\HXFix.u"
) "HXFix.u"

$pHxFixInt = Resolve-Artifact "" @(
    (Join-Path $root "HXFix\System\HXFix.int")
) "HXFix.int"

$pHxControllerU = Resolve-Artifact $HxControllerU @(
    (Join-Path $root "HXController\HXController.u"),
    (Join-Path $root "..\HXController\HXController.u"),
    "C:\Deus Ex\System\HXController.u"
) "HXController.u"

$pHxExe = Resolve-Artifact $HxExe @(
    (Join-Path $root "HXLauncher\Release\HX.exe"),
    (Join-Path $root "..\HXLauncher\Release\HX.exe")
) "HX.exe"

$pSdl3Dll = Resolve-Artifact $Sdl3Dll @(
    (Join-Path $root "HXLauncher\external\SDL3\lib\x86\SDL3.dll"),
    (Join-Path $root "..\HXLauncher\external\SDL3\lib\x86\SDL3.dll")
) "SDL3.dll"

$pHxCoopExe = Resolve-Artifact $HxCoopExe @(
    (Join-Path $root "steamlink\HXCoop.exe"),
    (Join-Path $root "..\deus-ex-coop\steamlink\HXCoop.exe")
) "HXCoop.exe"

$pSteamApi = $null
if ($IncludeSteamApi -or $SteamApiDll) {
    $pSteamApi = Resolve-Artifact $SteamApiDll @(
        (Join-Path $root "steamlink\redist\steam_api.dll"),
        (Join-Path $root "..\deus-ex-coop\steamlink\redist\steam_api.dll")
    ) "steam_api.dll"
}

$buildDir = Join-Path $root "dist\build"
$out = Join-Path $buildDir "DeusEx-Coop-Plus"
if (Test-Path $out) { Remove-Item $out -Recurse -Force }
New-Item -ItemType Directory -Force `
    (Join-Path $out "System"), `
    (Join-Path $out "HXCoop"), `
    (Join-Path $out "THIRD_PARTY_LICENSES") | Out-Null

# 1. Installer, batch launchers, README, CHANGES
Copy-Item (Join-Path $root "dist\src\*.bat") $out -Force
Copy-Item (Join-Path $root "dist\src\*.ps1") $out -Force
Copy-Item (Join-Path $root "dist\src\*.txt") $out -Force

# 2. Licensing & credits (required for GPLv3 + MIT + zlib compliance)
Copy-Item (Join-Path $root "LICENSE") $out -Force
Copy-Item (Join-Path $root "CREDITS.md") $out -Force
Copy-Item (Join-Path $root "THIRD_PARTY_LICENSES\*") (Join-Path $out "THIRD_PARTY_LICENSES\") -Force

# 3. System binaries
Copy-Item $pHxFixU, $pHxFixInt, $pHxControllerU, $pHxExe, $pSdl3Dll (Join-Path $out "System\") -Force

# 4. HXCoop
Copy-Item $pHxCoopExe (Join-Path $out "HXCoop\HXCoop.exe") -Force
[System.IO.File]::WriteAllText((Join-Path $out "HXCoop\steam_appid.txt"), "480", [System.Text.Encoding]::ASCII)
if ($pSteamApi) {
    Copy-Item $pSteamApi (Join-Path $out "HXCoop\steam_api.dll") -Force
    Write-Host "Bundled steam_api.dll from $pSteamApi"
} else {
    Write-Host "Note: steam_api.dll not bundled (pass -IncludeSteamApi to include it)."
}

# 5. Version tag
[System.IO.File]::WriteAllText((Join-Path $out "VERSION.txt"), "$Version`r`n", [System.Text.Encoding]::ASCII)

# 6. Zip
$zip = Join-Path $buildDir "DeusEx-Coop-Plus-$Version.zip"
if (Test-Path $zip) { Remove-Item $zip -Force }
Compress-Archive -Path (Join-Path $out "*") -DestinationPath $zip -CompressionLevel Optimal

$zipInfo = Get-Item $zip
Write-Host ""
Write-Host ("Built release archive: {0} ({1:N0} bytes)" -f $zipInfo.FullName, $zipInfo.Length)
