param(
    [string]$VcVars32 = "C:\Program Files\Microsoft Visual Studio\18\Community\VC\Auxiliary\Build\vcvars32.bat"
)
$ErrorActionPreference = "Stop"
$dir = Split-Path -Parent $MyInvocation.MyCommand.Path

if (-not (Test-Path $VcVars32)) {
    $candidates = @(
        "C:\Program Files\Microsoft Visual Studio\2022\Community\VC\Auxiliary\Build\vcvars32.bat",
        "C:\Program Files\Microsoft Visual Studio\2022\BuildTools\VC\Auxiliary\Build\vcvars32.bat",
        "C:\Program Files (x86)\Microsoft Visual Studio\2022\BuildTools\VC\Auxiliary\Build\vcvars32.bat"
    )
    foreach ($c in $candidates) {
        if (Test-Path $c) { $VcVars32 = $c; break }
    }
}
if (-not (Test-Path $VcVars32)) { throw "vcvars32.bat not found" }

$cmd = "`"$VcVars32`" && cd /d `"$dir`" && cl /nologo /O2 /W3 /D_CRT_SECURE_NO_WARNINGS hxcoop.c ws2_32.lib /Fe:HXCoop.exe && cl /nologo /O2 /W3 /LD /D_CRT_SECURE_NO_WARNINGS mock\mock_steam_api.c ws2_32.lib /Fe:mock\mock_steam_api.dll && del /q *.obj mock\*.obj mock\*.exp mock\*.lib 2>nul"
cmd.exe /c $cmd
if ($LASTEXITCODE -ne 0) { throw "MSVC build failed (exit $LASTEXITCODE)" }
Get-Item "$dir\HXCoop.exe", "$dir\mock\mock_steam_api.dll" | Select-Object Name, Length
