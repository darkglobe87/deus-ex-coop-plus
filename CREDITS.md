# Credits & Third-Party Licenses

This project builds directly on the work of several Deus Ex community authors and open-source libraries. Full license texts and notices are included in [`LICENSE`](LICENSE) and [`THIRD_PARTY_LICENSES/`](THIRD_PARTY_LICENSES/).

## Upstream Projects & Components

| Component | Original Author(s) | Upstream Repository / Site | License | How It Is Used Here |
| --- | --- | --- | --- | --- |
| **deus-ex-coop** (`HXFix`, `HXCoop`, installer/launchers) | cranebeaker & contributors | https://github.com/cranebeaker/deus-ex-coop | **MIT** ([`LICENSE-deus-ex-coop-MIT.txt`](THIRD_PARTY_LICENSES/LICENSE-deus-ex-coop-MIT.txt)) | Base for `HXFix/` (updated `HXFixGameInfo.uc`), `steamlink/` (added launcher config option & `-skipdialog`), and installer scripts. |
| **DXController** (`HXController` UI + SDL3 gamepad driver) | dsgls & contributors | https://github.com/dsgls/DXController | **GPLv3+** ([`LICENSE`](LICENSE)) | Base for optional client-only `HXController/` UnrealScript + button icons, and the SDL3 gamepad/bytepatch/UI-nav layer in `HXLauncher/`. |
| **Deus Exe** (Kentie's Launcher) | Marijn Kentie (`@mkentie`) | https://kentie.net/article/dxguide/ / https://github.com/mkentie/DeusExe | **No explicit OSI license** ([`NOTICE-DeusExe-Kentie.txt`](THIRD_PARTY_LICENSES/NOTICE-DeusExe-Kentie.txt)) | Original C++ launcher base (via `DXController/launcher`) adapted for `HX.exe` with D3D11, widescreen FOV, borderless window, GUI scaling, and Raw Input. |
| **HX (0.9.89.4)** | Sebastian Kaufel (Hanfling) | https://builds.hx.hanfling.de/ | Proprietary / freeware mod (not redistributed here) | Downloaded directly from Hanfling's official build server at install time and verified by SHA-256. Never committed or modified. |
| **SDL3** | Sam Lantinga & SDL contributors | https://github.com/libsdl-org/SDL | **zlib** ([`LICENSE-SDL3-zlib.txt`](THIRD_PARTY_LICENSES/LICENSE-SDL3-zlib.txt)) | Dynamically linked (`SDL3.dll`) by `HX.exe` for Xbox, PlayStation, Switch, and generic gamepad input. |
| **doctest** | Viktor Kirilov | https://github.com/doctest/doctest | **MIT** ([`LICENSE-doctest-MIT.txt`](THIRD_PARTY_LICENSES/LICENSE-doctest-MIT.txt)) | Single-header C++ unit test framework in `HXLauncher/tests/doctest.h`. |
| **Deus Ex 1.112fm SDK** | Ion Storm | Public SDK headers/libs | Copyright Ion Storm (no license claim made) | Headers and import libraries in `HXLauncher/games/DeusEx/` used to link `HX.exe` against stock game DLLs. |
| **Direct3D 11 Renderer (`D3D11Drv`)** | darknovismc | Unreal Engine 1 DX11 Renderer | Separate mod (not redistributed here) | Optional renderer installed separately by the user into `Deus Ex\System\`; `HX.exe` automatically applies `Precache=False` when D3D11 is active. |
| **Steamworks SDK (`steam_api.dll`)** | Valve Corporation | Steamworks / Steamworks.NET | Proprietary (never committed to git) | Used by `HXCoop.exe` for Steam P2P relay. Not tracked in this repository. |

## Repository License

All original modifications in this repository are released under the **GNU General Public License v3.0 or later (GPLv3+)** (see [`LICENSE`](LICENSE)) for full compatibility with `DXController` (GPLv3+) and `deus-ex-coop` (MIT). Upstream copyright notices and license terms remain intact for each respective component.
