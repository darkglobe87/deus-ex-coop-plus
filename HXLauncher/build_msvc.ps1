param(
    [string]$VcVars32 = "C:\Program Files\Microsoft Visual Studio\18\Community\VC\Auxiliary\Build\vcvars32.bat",
    [string]$Version = "v1.0.0-hxcoop",
    [switch]$TestsOnly
)
$ErrorActionPreference = "Stop"
$dir = Split-Path -Parent $MyInvocation.MyCommand.Path
$src = Join-Path $dir "src"
$tests = Join-Path $dir "tests"
$out = Join-Path $dir "Release"
$obj = Join-Path $dir "_work\obj"
$testOut = Join-Path $tests "Release"
$testObj = Join-Path $dir "_work\test_obj"

New-Item -ItemType Directory -Force $out, $obj, $testOut, $testObj | Out-Null

# Ensure SDL3 headers/libs are fetched if not present
if (-not $TestsOnly -and -not (Test-Path (Join-Path $dir "external\SDL3\include\SDL3\SDL.h"))) {
    Write-Host "SDL3 not found in external\SDL3; running fetch-sdl3.ps1 ..."
    & powershell.exe -NoProfile -ExecutionPolicy Bypass -File (Join-Path $dir "fetch-sdl3.ps1")
    if ($LASTEXITCODE -ne 0) { throw "fetch-sdl3.ps1 failed" }
}

# Generate version_generated.h
$env:LAUNCHER_VERSION = $Version
& powershell.exe -NoProfile -ExecutionPolicy Bypass -File (Join-Path $dir "gen-version.ps1") -OutputPath (Join-Path $src "version_generated.h")
if ($LASTEXITCODE -ne 0) { throw "gen-version failed" }

if (-not (Test-Path $VcVars32)) {
    foreach ($c in @(
        "C:\Program Files\Microsoft Visual Studio\2022\Community\VC\Auxiliary\Build\vcvars32.bat",
        "C:\Program Files\Microsoft Visual Studio\2022\BuildTools\VC\Auxiliary\Build\vcvars32.bat",
        "C:\Program Files (x86)\Microsoft Visual Studio\2022\BuildTools\VC\Auxiliary\Build\vcvars32.bat"
    )) { if (Test-Path $c) { $VcVars32 = $c; break } }
}
if (-not (Test-Path $VcVars32)) { throw "vcvars32.bat not found" }

$pchFiles = @(
    "CrashContext.cpp", "DataDirDialog.cpp", "DialogHost.cpp", "DialogPadNav.cpp",
    "FixApp.cpp", "Gamepad.cpp", "Launcher.cpp", "LauncherDialog.cpp",
    "LevelWatch.cpp", "Misc.cpp", "RawInput.cpp"
)
$noPchFiles = @(
    "AxisMapParse.cpp", "ButtonMapResolve.cpp", "BytePatch.cpp", "ConfigOverride.cpp",
    "CrashRecord.cpp", "CursorPolicy.cpp", "ExecHook.cpp", "FancyTreeView.cpp",
    "FileManagerDeusExe.cpp", "FramePacing.cpp", "FrameStats.cpp", "FreeSpaceFix.cpp",
    "GUIScalingFix.cpp", "LogPath.cpp", "LogTime.cpp", "NativeHooks.cpp",
    "PadActivity.cpp", "PadNavGraph.cpp", "PadRepeat.cpp", "StartupHeader.cpp",
    "StickResponse.cpp", "SubTitleFix.cpp"
)
$pureUnitFiles = @(
    "AxisMapParse.cpp", "ButtonMapResolve.cpp", "CrashRecord.cpp", "CursorPolicy.cpp",
    "FramePacing.cpp", "FrameStats.cpp", "LogPath.cpp", "LogTime.cpp",
    "PadActivity.cpp", "PadNavGraph.cpp", "PadRepeat.cpp", "StartupHeader.cpp",
    "StickResponse.cpp"
)
$testFiles = (Get-ChildItem -Path $tests -Filter "*.cpp" | ForEach-Object { $_.Name })

$inc = @(
    "-I`"$dir\games\DeusEx\engine\inc`"",
    "-I`"$dir\games\DeusEx\core\inc`"",
    "-I`"$dir\games\DeusEx\window\inc`"",
    "-I`"$dir\games\DeusEx\deusex\inc`"",
    "-I`"$dir\games\DeusEx\extension\inc`"",
    "-I`"$dir\detours`"",
    "-I`"$dir\external\SDL3\include`""
) -join " "

$defs = '/DUNICODE /D_UNICODE /DNDEBUG /DPROJECTNAME=L\"DeusExe\" /D_USE_MATH_DEFINES /DNOMINMAX /D_REALLY_WANT_DEBUG /DWINDOWS_IGNORE_PACKING_MISMATCH'
$commonFlags = "/nologo /c /O2 /MD /GS- /arch:SSE2 /fp:fast /GR- /Gy /Zp4 /Zc:wchar_t- /Zc:forScope- /Zc:rvalueCast /permissive /EHsc /W4 /WX /wd4121 /Fo`"$obj\\`""
$pchList = ($pchFiles | ForEach-Object { "`"$src\$_`"" }) -join " "
$noPchList = ($noPchFiles | ForEach-Object { "`"$src\$_`"" }) -join " "

$libs = @(
    "uxtheme.lib", "Shlwapi.lib", "Comctl32.lib", "SDL3.lib", "delayimp.lib",
    "user32.lib", "gdi32.lib", "kernel32.lib", "advapi32.lib", "shell32.lib", "ole32.lib", "winmm.lib", "dbghelp.lib",
    "`"$dir\games\DeusEx\engine\lib\engine.lib`"",
    "`"$dir\games\DeusEx\core\lib\core.lib`"",
    "`"$dir\games\DeusEx\extension\lib\extension.lib`"",
    "`"$dir\games\DeusEx\window\lib\window.lib`""
) -join " "

$bat = Join-Path $dir "_work\build_all.bat"
$pureList = ($pureUnitFiles | ForEach-Object { "`"$src\$_`"" }) -join " "
$tList = ($testFiles | ForEach-Object { "`"$tests\$_`"" }) -join " "

$batContent = if ($TestsOnly) { @"
@echo off
call "$VcVars32" || exit /b 1
echo [5/5] Building and running unit tests...
cl /nologo /c /O2 /MD /EHsc /W4 /WX /wd5285 /DUNICODE /D_UNICODE /DNOMINMAX /I"$src" /I"$tests" /Fo"$testObj\\" $pureList $tList || exit /b 1
link /nologo /SUBSYSTEM:CONSOLE /OUT:"$testOut\tests.exe" "$testObj\*.obj" user32.lib || exit /b 1
"$testOut\tests.exe" || exit /b 1
"@ } else { @"
@echo off
call "$VcVars32" || exit /b 1
cd /d "$src" || exit /b 1

echo [1/5] Compiling resources...
rc /nologo /fo "$obj\res.res" "$src\res.rc" || exit /b 1

echo [2/5] Building precompiled header...
cl $commonFlags $inc $defs /Yc"stdafx.h" /Fp"$obj\HX.pch" "$src\stdafx.cpp" || exit /b 1

echo [3/5] Compiling launcher sources...
cl $commonFlags $inc $defs /Yu"stdafx.h" /Fp"$obj\HX.pch" $pchList || exit /b 1
cl $commonFlags $inc $defs $noPchList || exit /b 1

echo [4/5] Linking HX.exe...
link /nologo /SUBSYSTEM:WINDOWS /MANIFEST:EMBED /OPT:REF /OPT:ICF /NXCOMPAT:NO /STACK:2097152 /LARGEADDRESSAWARE /LIBPATH:"$dir\external\SDL3\lib\x86" /DELAYLOAD:SDL3.dll /OUT:"$out\HX.exe" "$obj\*.obj" "$obj\res.res" $libs || exit /b 1

echo [5/5] Building and running unit tests...
cl /nologo /c /O2 /MD /EHsc /W4 /WX /wd5285 /DUNICODE /D_UNICODE /DNOMINMAX /I"$src" /I"$tests" /Fo"$testObj\\" $pureList $tList || exit /b 1
link /nologo /SUBSYSTEM:CONSOLE /OUT:"$testOut\tests.exe" "$testObj\*.obj" user32.lib || exit /b 1
"$testOut\tests.exe" || exit /b 1
"@ }

Set-Content -Path $bat -Value $batContent -Encoding ASCII
cmd.exe /c "`"$bat`""
if ($LASTEXITCODE -ne 0) { throw "HXLauncher build failed (exit $LASTEXITCODE)" }
Get-Item "$out\HX.exe" | Select-Object Name, Length
