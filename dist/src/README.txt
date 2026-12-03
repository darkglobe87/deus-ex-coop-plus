Deus Ex Co-op Plus (HX + HXFix + HXCoop + Modern Launcher + Optional Controller)
================================================================================

Play the full Deus Ex: Game of the Year Edition campaign in co-op with:
  - HX 0.9.89.4 (downloaded automatically from Hanfling's build server on install)
  - HXFix co-op bugfixes & campaign save/continue (by cranebeaker & contributors)
  - HXCoop Steam P2P relay (no IP address or port forwarding needed)
  - Modernized HX.exe launcher (Direct3D 11 support, Auto-FOV, borderless window,
    GUI scaling, Raw Input, high-res FPS pacing)
  - 100% optional client-side controller support (Xbox/PlayStation/Switch via SDL3):
    keyboard+mouse players and controller players can play together seamlessly!

Stock DeusEx.u and HX.u are NEVER modified.

REQUIREMENTS
  - Deus Ex: Game of the Year Edition (Steam or GOG)
  - Steam running (for Steam P2P play; IP fallback .bat files also included)
  - Optional for Direct3D 11 rendering:
      1. darknovismc's D3D11Drv files placed in Deus Ex\System\
      2. 32-bit Visual C++ 2010 Redistributable (MSVCR100.dll / MSVCP100.dll):
         winget install Microsoft.VCRedist.2010.x86

INSTALL (everyone)
  1. Unzip anywhere.
  2. Double-click Install.bat. It finds Deus Ex automatically (or asks for the
     folder), downloads HX 0.9.89.4, installs all co-op components, and adds a
     "Deus Ex Co-op" shortcut to your Desktop.

PLAY
  Start Steam, then open "Deus Ex Co-op" on your Desktop:
    1 = Host a new co-op game on Liberty Island.
    2 = Join a Steam friend who is hosting.
    3 = Continue the last saved co-op campaign.
    4 = Video, Renderer & Controller settings (pick Direct3D 11, resolution,
        borderless mode, FOV, and toggle optional Controller Support on/off).

  Keep the small HXCoop console window open while playing.
  Steam will show you as playing "Spacewar" (AppID 480) — this is normal and is
  how Steam P2P networking connects players without port forwarding.

CONTROLLER SUPPORT (OPTIONAL, PER-PLAYER)
  - Disabled by default so keyboard+mouse players get the standard HX UI.
  - To enable: open "Deus Ex Co-op", press 4 (or run "Configure Video & Controller.bat"
    in Deus Ex\System), tick "Enable Controller Support (HXController)", and save.
  - You can also override per launch with command-line flags -controller or -nocontroller.
  - Mix freely: KB+M host + Controller client, Controller host + KB+M client, or all
    controller / all KB+M all work together in the same session.

WITHOUT STEAM (IP / VPN FALLBACK)
  In Deus Ex\System:
    "Host Co-op (IP).bat"     (UDP 7790-7792 forwarded, or Tailscale/ZeroTier/Radmin VPN)
    "Join Co-op (IP).bat"
    "Continue Co-op (IP).bat"
    "Configure Video & Controller.bat"

CREDITS & LICENSING
  See LICENSE, CREDITS.md, and THIRD_PARTY_LICENSES\ included in this package.
