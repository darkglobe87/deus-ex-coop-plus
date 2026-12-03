# Deus Ex Co-op Plus

Play the entire *Deus Ex: Game of the Year Edition* campaign in co-op with:

- **HX 0.9.89.4 + HXFix + HXCoop** (based on [`cranebeaker/deus-ex-coop`](https://github.com/cranebeaker/deus-ex-coop)): co-op bugfixes, campaign save/continue, and Steam P2P play with zero port forwarding.
- **Modernized `HX.exe` Launcher** (based on Kentie's [`DeusExe`](https://kentie.net/article/dxguide/) + [`dsgls/DXController`](https://github.com/dsgls/DXController)): Direct3D 11 renderer compatibility (`Precache=False` enforced automatically), widescreen Auto-FOV, borderless fullscreen, GUI scaling, Raw Input, and high-resolution frame pacing.
- **100% Optional Client-Side Controller Support (`HXController.u`)**: full Xbox/PlayStation/Switch gamepad support via SDL3 (weapon & aug radial wheels, HX Persona/Inventory/MedBot/Keypad/Terminal/Security Camera/Conversation UI, on-screen keyboard). Disabled by default, never added to `ServerPackages`, so **keyboard+mouse and controller players can play together in the exact same co-op session**.
- **Zero stock package edits**: `DeusEx.u` and `HX.u` are never modified, and stock `HX.exe` is backed up to `HX_orig.exe`.

---

## Quick Start (Players)

### Requirements
- *Deus Ex: Game of the Year Edition* (Steam or GOG).
- Steam running (for Steam P2P networking; IP/VPN fallback `.bat` files are also included).
- *(Optional, for Direct3D 11 rendering)*:
  1. Download darknovismc's `D3D11Drv` renderer and extract its Deus Ex files into `Deus Ex\System\`.
  2. Install the **32-bit Visual C++ 2010 Redistributable** (required by `d3d11drv.dll` and `Effects11.dll`):
     ```powershell
     winget install Microsoft.VCRedist.2010.x86
     ```

### Install
1. Download and unzip the latest release (`DeusEx-Coop-Plus-<version>.zip`).
2. Double-click **`Install.bat`**.
   - Auto-detects your Steam/GOG *Deus Ex* folder (or asks you to paste it).
   - Downloads & SHA-256 verifies stock **HX 0.9.89.4** from Hanfling's official build server if not already installed.
   - Installs `HXFix.u`, modernized `HX.exe` + `SDL3.dll`, optional `HXController.u`, `HXCoop.exe`, batch launchers, and adds a **`Deus Ex Co-op`** shortcut to your Desktop.

### Play
Open **`Deus Ex Co-op`** on your Desktop (with Steam running):
- **`1`** — Host a new co-op campaign (Liberty Island)
- **`2`** — Join a Steam friend who is hosting
- **`3`** — Continue the last saved co-op campaign
- **`4`** — **Video, Renderer & Controller settings** (select Direct3D 11, resolution, borderless window, FOV, and toggle optional **Enable Controller Support (HXController)**)

> **Mixed KB+M + Controller Co-op:** Each player chooses independently in option **`4`** (or via `-controller` / `-nocontroller`). A keyboard+mouse host and a controller client (or vice versa) can play the entire campaign together with zero conflicts.

---

## Building From Source (Developers)

### Prerequisites (Windows)
- Visual Studio 2022 (or 2026) with **Desktop development with C++** (x86 32-bit MSVC toolset + Windows SDK).
- A local copy of *Deus Ex: GOTY* with HX 0.9.89.4 installed (provides `System\HCC.exe` for compiling UnrealScript).

### Build All Components
```powershell
# 1. Build modernized HX.exe launcher (auto-downloads SDL3 3.4.14 and runs all 157 unit tests)
powershell -NoProfile -ExecutionPolicy Bypass -File HXLauncher\build_msvc.ps1

# 2. Build HXCoop.exe Steam P2P relay (+ mock_steam_api.dll for local testing)
powershell -NoProfile -ExecutionPolicy Bypass -File steamlink\build_msvc.ps1

# 3. Compile HXFix.u (requires HCC.exe in your Deus Ex\System folder)
powershell -NoProfile -ExecutionPolicy Bypass -File HXFix\build_hxfix.ps1 -GameDir "C:\Deus Ex"

# 4. Compile optional client-only HXController.u (auto-generates PCX textures from assets\)
powershell -NoProfile -ExecutionPolicy Bypass -File HXController\build_hxcontroller.ps1 -GameDir "C:\Deus Ex"

# 5. Package a distributable player zip (dist\build\DeusEx-Coop-Plus-<ver>.zip)
powershell -NoProfile -ExecutionPolicy Bypass -File tools\make_release.ps1 -Version "1.0.0"
```

Pass `-IncludeSteamApi` to `make_release.ps1` only if you have placed 32-bit `steam_api.dll` in `steamlink\redist\steam_api.dll`.

---

## Repository Layout

| Path | Description |
| --- | --- |
| `HXFix/` | UnrealScript co-op bugfixes (fork of `cranebeaker/deus-ex-coop`, adding `CheckPlayerWindow`/`CheckPlayerConsole` overrides in `HXFixGameInfo.uc` for optional client UI compatibility). |
| `steamlink/` | `HXCoop.exe` Steam P2P relay + interactive menu (`1` Host, `2` Join, `3` Continue, `4` Video/Controller Settings) and `mock/` test harness. |
| `HXLauncher/` | Modernized 32-bit C++ `HX.exe` launcher (D3D11, Auto-FOV, borderless, GUI scaling, Raw Input, high-res FPS pacing, optional SDL3 gamepad engine) + doctest unit test suite. |
| `HXController/` | Optional client-only UnrealScript controller UI package (`66` `.uc` classes + button prompt assets + PCX generator). |
| `dist/src/` | End-user one-click installer (`Install.bat`, `Install-HXCoopPlus.ps1`) and `.bat` launchers. |
| `tools/` | Release packager (`make_release.ps1`) and live multi-client test helpers. |
| `THIRD_PARTY_LICENSES/` | Preserved upstream license files and copyright notices. |

---

## Licensing & Attribution

This project is licensed under the **GNU General Public License v3.0 or later (`GPLv3+`)** — see [`LICENSE`](LICENSE) and [`CREDITS.md`](CREDITS.md) for full details and upstream attributions:

- **HXFix & HXCoop** are derived from [`cranebeaker/deus-ex-coop`](https://github.com/cranebeaker/deus-ex-coop) (**MIT License**).
- **HXController & SDL3 gamepad support** are derived from [`dsgls/DXController`](https://github.com/dsgls/DXController) (**GPLv3+**).
- **HXLauncher** is derived (via `DXController`) from **Deus Exe** by Marijn Kentie ([`kentie.net`](https://kentie.net/article/dxguide/) / [`mkentie/DeusExe`](https://github.com/mkentie/DeusExe)). Original copyright remains with Marijn Kentie; see [`THIRD_PARTY_LICENSES/NOTICE-DeusExe-Kentie.txt`](THIRD_PARTY_LICENSES/NOTICE-DeusExe-Kentie.txt).
- **SDL3** is licensed under the **zlib License**; **doctest** is licensed under the **MIT License**.
- **HX 0.9.89.4** (Hanfling), **D3D11Drv** (darknovismc), and **`steam_api.dll`** (Valve) are **not** included in this repository.
