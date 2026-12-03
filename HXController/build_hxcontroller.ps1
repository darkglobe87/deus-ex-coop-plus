param(
    [string]$GameDir = "C:\Deus Ex"
)

$ErrorActionPreference = "Stop"
$SrcDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$TexDir = Join-Path $SrcDir "Textures"
$pcxCount = if (Test-Path $TexDir) { (Get-ChildItem $TexDir -Filter "*.pcx" -ErrorAction SilentlyContinue).Count } else { 0 }
if ($pcxCount -eq 0) {
    Write-Host "Generating PCX textures via gen_textures.ps1 ..."
    & powershell.exe -NoProfile -ExecutionPolicy Bypass -File (Join-Path $SrcDir "gen_textures.ps1")
    if ($LASTEXITCODE -ne 0) { throw "gen_textures.ps1 failed (exit $LASTEXITCODE)" }
}
$DstPkg = Join-Path $GameDir "HXController"
$SysDir = Join-Path $GameDir "System"
$HxIni  = Join-Path $SysDir "HX.ini"

Write-Host "Staging HXController sources (converting LF -> CRLF) into $DstPkg ..."
New-Item -ItemType Directory -Force -Path (Join-Path $DstPkg "Classes")  | Out-Null
New-Item -ItemType Directory -Force -Path (Join-Path $DstPkg "Textures") | Out-Null

# Clean stale .uc files
Get-ChildItem (Join-Path $DstPkg "Classes") -Filter "*.uc" -ErrorAction SilentlyContinue | Remove-Item -Force

$enc = [System.Text.Encoding]::GetEncoding(28591)
$ucFiles = Get-ChildItem (Join-Path $SrcDir "Classes") -Filter "*.uc"
foreach ($f in $ucFiles) {
    $txt = [System.IO.File]::ReadAllText($f.FullName, $enc)
    $txt = $txt -replace "`r`n", "`n"
    $txt = $txt -replace "`n", "`r`n"
    [System.IO.File]::WriteAllText((Join-Path $DstPkg "Classes\$($f.Name)"), $txt, $enc)
}
Copy-Item (Join-Path $SrcDir "Textures\*.pcx") (Join-Path $DstPkg "Textures\") -Force
Write-Host ("Staged {0} .uc files and {1} .pcx textures." -f $ucFiles.Count, (Get-ChildItem (Join-Path $DstPkg "Textures") -Filter "*.pcx").Count)

# Ensure EditPackages=HXController is in HX.ini (NEVER ServerPackages!)
$iniText = [System.IO.File]::ReadAllText($HxIni, $enc)
if ($iniText -notmatch '(?m)^EditPackages=HXController\s*$') {
    if ($iniText -match '(?m)^EditPackages=HXFix\s*$') {
        $iniText = $iniText -replace '(?m)^(EditPackages=HXFix\s*)$', "`$1`r`nEditPackages=HXController"
    } else {
        $iniText = $iniText -replace '(?m)^(EditPackages=HX\s*)$', "`$1`r`nEditPackages=HXController"
    }
    [System.IO.File]::WriteAllText($HxIni, $iniText, $enc)
    Write-Host "Added EditPackages=HXController to HX.ini"
}

# Remove existing HXController.u so HCC compiles cleanly
$outU = Join-Path $SysDir "HXController.u"
if (Test-Path $outU) { Remove-Item $outU -Force }

Write-Host "Running HCC.exe make ..."
Push-Location $SysDir
try {
    & ".\HCC.exe" make
    $rc = $LASTEXITCODE
} finally {
    Pop-Location
}

if ($rc -ne 0 -or -not (Test-Path $outU)) {
    throw "HCC.exe make failed with exit code $rc"
}

$uInfo = Get-Item $outU
Write-Host ("SUCCESS: Built {0} ({1} bytes)" -f $uInfo.FullName, $uInfo.Length)
# Also copy artifact back into workspace
Copy-Item $outU (Join-Path $SrcDir "HXController.u") -Force
