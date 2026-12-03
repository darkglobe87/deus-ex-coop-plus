param(
    [string]$GameDir = "C:\Deus Ex"
)

$ErrorActionPreference = "Stop"
$SrcDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$DstPkg = Join-Path $GameDir "HXFix"
$SysDir = Join-Path $GameDir "System"

if (-not (Test-Path (Join-Path $SysDir "HCC.exe"))) {
    throw "HCC.exe not found in $SysDir. Install HX 0.9.89.4 first."
}

Write-Host "Staging HXFix sources (converting LF -> CRLF) into $DstPkg ..."
New-Item -ItemType Directory -Force -Path (Join-Path $DstPkg "Classes") | Out-Null
Get-ChildItem (Join-Path $DstPkg "Classes") -Filter "*.uc" -ErrorAction SilentlyContinue | Remove-Item -Force

$enc = [System.Text.Encoding]::GetEncoding(28591)
$ucFiles = Get-ChildItem (Join-Path $SrcDir "Classes") -Filter "*.uc"
foreach ($f in $ucFiles) {
    $txt = [System.IO.File]::ReadAllText($f.FullName, $enc)
    $txt = $txt -replace "`r`n", "`n"
    $txt = $txt -replace "`n", "`r`n"
    [System.IO.File]::WriteAllText((Join-Path $DstPkg "Classes\$($f.Name)"), $txt, $enc)
}
Copy-Item (Join-Path $SrcDir "System\HXFix.int") $SysDir -Force

# Register EditPackages=HXFix, ServerPackages=HXFix, and fixed ServerActors in HX.ini and HXDefault.ini
foreach ($name in @("HX.ini", "HXDefault.ini")) {
    $ini = Join-Path $SysDir $name
    if (-not (Test-Path $ini)) { continue }
    $lines = [System.IO.File]::ReadAllLines($ini, $enc)
    $out = New-Object System.Collections.Generic.List[string]
    foreach ($l in $lines) {
        if ($l -match '^(ServerPackages|EditPackages)=HXFix\s*$') { continue }
        if ($l -match '^ServerActors=HX\.HXUdpServerQuery\s*$') {
            $l = 'ServerActors=HXFix.HXFixUdpServerQuery'
        }
        $out.Add($l)
        if ($l -match '^ServerPackages=HX\s*$') { $out.Add('ServerPackages=HXFix') }
        if ($l -match '^EditPackages=HX\s*$')   { $out.Add('EditPackages=HXFix') }
    }
    [System.IO.File]::WriteAllLines($ini, $out, $enc)
}

$outU = Join-Path $SysDir "HXFix.u"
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
Copy-Item $outU (Join-Path $SrcDir "HXFix.u") -Force
