//=============================================================================
// HXControllerRootWindow — HXRootWindow subclass providing optional
// client-side gamepad UI navigation, radial wheel, overlays, and on-screen
// keyboard for deus-ex-coop (HX + HXFix).
//
// Because it extends HXRootWindow, all HX.u and HXFix.u casts to HXRootWindow
// (HXFixClientCleanup, HXFixPersonaScreenInventory, HXFixWeaponSync,
// HXFixGameReplicationInfo) continue to work identically.
//=============================================================================
class HXControllerRootWindow extends HXRootWindow;

var RadialMenuWindow radial;
var OnScreenKeyboardWindow keyboard;

const CM_Gamepad = 0;
const CM_Mouse   = 1;
var int cursorMode;
var float lastCursorX, lastCursorY;

var MenuFocusOverlay focusOverlay;
var ControllerHintOverlay hintOverlay;

// Remembers the last HX persona tab index opened (0..7, 0 = Inventory).
var int LastPersonaTab;

// Nav controller registry (subclass-aware matching via ClassIsChildOf).
var Class<MenuNavController> navClasses[64];
var Class<Window>            navScreenKeys[64];
var MenuNavController        navInstances[64];
var int                      navCount;

var MenuNavController activeNav;
var string lastDiagTopName;
var int lastTickClockMs;

event InitWindow()
{
    Super.InitWindow();

    radial = RadialMenuWindow(NewChild(Class'RadialMenuWindow'));
    radial.SetWindowAlignments(HALIGN_Full, VALIGN_Full, 0, 0);

    focusOverlay = MenuFocusOverlay(NewChild(Class'MenuFocusOverlay'));
    focusOverlay.SetWindowAlignments(HALIGN_Full, VALIGN_Full, 0, 0);

    hintOverlay = ControllerHintOverlay(NewChild(Class'ControllerHintOverlay'));
    hintOverlay.SetWindowAlignments(HALIGN_Full, VALIGN_Full, 0, 0);

    keyboard = OnScreenKeyboardWindow(NewChild(Class'OnScreenKeyboardWindow'));
    keyboard.SetWindowAlignments(HALIGN_Full, VALIGN_Full, 0, 0);

    RegisterNavControllers();
    cursorMode = CM_Gamepad;

    Log("DXC-NAV HX-ROOT-INIT class=" $ string(Class)
        $ " navCount=" $ string(navCount));
}

function RegisterNavControllers()
{
    // HX Persona screens (ClassIsChildOf automatically matches HXFixPersonaScreenInventory, etc.)
    RegisterNav(Class'HX.HXPersonaScreenInventory',            Class'HXInvNavController');
    RegisterNav(Class'HX.HXPersonaScreenHealth',               Class'HXHealthNavController');
    RegisterNav(Class'HX.HXPersonaScreenHealthMedBot',         Class'HXMedBotHealthNavController');
    RegisterNav(Class'HX.HXPersonaScreenAugmentations',        Class'HXAugsNavController');
    RegisterNav(Class'HX.HXPersonaScreenAugmentationsMedBot',  Class'HXAugInstallNavController');
    RegisterNav(Class'HX.HXPersonaScreenSkills',               Class'HXSkillsNavController');
    RegisterNav(Class'HX.HXPersonaScreenGoals',                Class'HXGoalsNavController');
    RegisterNav(Class'HX.HXPersonaScreenConversations',        Class'HXConvNavController');
    RegisterNav(Class'HX.HXPersonaScreenImages',               Class'HXImagesNavController');
    RegisterNav(Class'HX.HXPersonaScreenLogs',                 Class'HXLogsNavController');

    // HX standalone modal devices
    RegisterNav(Class'HX.HXHUDKeypadWindow',                   Class'HXKeypadNavController');
    RegisterNav(Class'HX.HXHUDRechargeWindow',                 Class'HXRechargeNavController');

    // HX menus (HXMenuUIMenuWindow covers HXMenuMain, HXMenuSettings, HXControllerMenuSettings)
    RegisterNav(Class'HX.HXMenuUIMenuWindow',                  Class'HXMenuMainNavController');
    RegisterNav(Class'HX.HXMenuUIScreenWindow',                Class'OptionsNavController');
    RegisterNav(Class'MenuScreenController',                   Class'OptionsNavController');
    RegisterNav(Class'DeusEx.MenuScreenThemesLoad',            Class'ThemesLoadNavController');
    RegisterNav(Class'DeusEx.MenuScreenThemesSave',            Class'ThemesSaveNavController');
    RegisterNav(Class'DeusEx.MenuUIMessageBoxWindow',          Class'MessageBoxNavController');

    // HX conversations (HXConWindow covers HXConWindow, HXConWindowActive, HXConWindowActive2)
    RegisterNav(Class'HX.HXConWindow',                         Class'HXConversationNavController');

    // HX network terminals (covers HXNetworkTerminal* and HXFixNetworkTerminal*)
    RegisterNav(Class'HX.HXNetworkTerminal',                   Class'HXNetworkTerminalNavController');
}

function RegisterNav(Class<Window> screenClass, Class<MenuNavController> navClass)
{
    if (navCount >= ArrayCount(navClasses))
        return;
    navScreenKeys[navCount] = screenClass;
    navClasses[navCount] = navClass;
    navInstances[navCount] = None;
    navCount++;
}

function MenuNavController GetOrCreateNav(int idx)
{
    if (navInstances[idx] == None && navClasses[idx] != None)
        navInstances[idx] = new(None) navClasses[idx];
    return navInstances[idx];
}

// Subclass-aware registry lookup: exact class match wins immediately; otherwise
// pick the most-specific registered base class (e.g. HXPersonaScreenHealthMedBot
// beats HXPersonaScreenHealth, and HXFixPersonaScreenInventory matches
// HXPersonaScreenInventory).
function int FindNavIndex(Class screenClass)
{
    local int i, bestIdx;

    if (screenClass == None)
        return -1;

    // Exclude CustomizeKeys (list-based key binder out of scope).
    if (ClassIsChildOf(screenClass, Class'HX.HXMenuScreenCustomizeKeys'))
        return -1;

    bestIdx = -1;
    for (i = 0; i < navCount; i++)
    {
        if (navScreenKeys[i] == screenClass)
            return i;
        if (navScreenKeys[i] != None && ClassIsChildOf(screenClass, navScreenKeys[i]))
        {
            if (bestIdx < 0 || ClassIsChildOf(navScreenKeys[i], navScreenKeys[bestIdx]))
                bestIdx = i;
        }
    }
    return bestIdx;
}

// Client-side menu injection: swap HXMenuSettings -> HXControllerMenuSettings
// so the Controller settings entry appears without modifying HX.u.
function DeusExBaseWindow InvokeMenuScreen(Class<DeusExBaseWindow> ScreenClass, optional bool bNoPause)
{
    if (ScreenClass == Class'HX.HXMenuSettings')
        ScreenClass = Class'HXControllerMenuSettings';
    return Super.InvokeMenuScreen(ScreenClass, bNoPause);
}

// Toggle persona screen (Back / Start button). Uses HXRootWindow's
// DataVaultFunctions / ShowInventoryWindowClass (which HXFixClientCleanup
// updates to HXFixPersonaScreenInventory).
function TogglePlayerMenuWindow()
{
    local DeusExPlayer p;
    local HXPersonaScreenBaseWindow topPersona;
    local Class<HXPersonaScreenBaseWindow> targetClass;
    local int tabIdx;

    p = DeusExPlayer(parentPawn);
    if (p == None)
        return;

    topPersona = HXPersonaScreenBaseWindow(GetTopWindow());
    if (topPersona != None)
    {
        tabIdx = FindPersonaScreenIndex(topPersona.Class);
        if (tabIdx >= 0)
            LastPersonaTab = tabIdx;
        topPersona.SaveSettings();
        PopWindow();
        return;
    }

    // If another menu (e.g. HXMenuMain / Pause) is open, close it via Escape
    // unless we are on the title/intro map.
    if (GetTopWindow() != None)
    {
        if (!AtIntroMap())
            GetTopWindow().VirtualKeyPressed(IK_Escape, false);
        return;
    }

    if (p.RestrictInput() || AtIntroMap())
        return;

    targetClass = GetPersonaTabClass(LastPersonaTab);
    if (targetClass == None)
        targetClass = ShowInventoryWindowClass;
    if (targetClass == None)
        targetClass = Class'HX.HXPersonaScreenInventory';

    ShowDataVaultWindow(targetClass);
}

function MenuNavController FindTopmostModalNav(out Window outScreen)
{
    local Window c;
    local int idx;

    outScreen = None;
    c = GetTopChild();
    while (c != None)
    {
        if (DeusExBaseWindow(c) != None && c.GetParent() == Self)
        {
            outScreen = c;
            idx = FindNavIndex(c.Class);
            if (idx >= 0)
                return GetOrCreateNav(idx);
            return None;
        }
        c = c.GetLowerSibling();
    }
    return None;
}

function SwitchActiveNav(MenuNavController desired, Window desiredScreen)
{
    if (activeNav == desired
        && (desired == None || activeNav.screen == desiredScreen))
        return;

    if (activeNav != None)
    {
        if (activeNav.screen != None)
            class'HXControllerDebug'.static.NavLog(
                "DXC-NAV SWITCH detach=" $ string(activeNav.screen.Class));
        activeNav.Detach();
    }
    activeNav = desired;
    if (activeNav != None)
    {
        activeNav.Attach(desiredScreen);
        class'HXControllerDebug'.static.NavLog(
            "DXC-NAV SWITCH attach=" $ string(desiredScreen.Class));

        if (focusOverlay != None)
            focusOverlay.Raise();
        if (hintOverlay != None)
            hintOverlay.Raise();

        if (cursorMode == CM_Gamepad)
        {
            ShowCursor(False);
            GetCursorPos(lastCursorX, lastCursorY);
        }
    }
    else
    {
        ShowCursor(True);
    }
}

function OpenKeyboard(MenuUIEditWindow target, Window ownerScreen, string label,
                      optional string allowedChars)
{
    if (keyboard == None || target == None)
        return;
    keyboard.Open(target, ownerScreen, label, allowedChars);
}

function GamepadNavLog(coerce string msg)
{
    class'HXControllerDebug'.static.NavLog(msg);
}

function GamepadDebugLog(coerce string msg)
{
    class'HXControllerDebug'.static.DebugLog(msg);
}

function bool CloseGamepadKeyboard()
{
    if (keyboard != None && keyboard.bOpen)
    {
        keyboard.CloseKbd("Esc");
        if (activeNav != None)
            activeNav.KeyboardClosed();
        return true;
    }
    return false;
}

event DescendantAdded(Window descendant)
{
    local int idx;
    local bool bIsModalScreen;
    local HXPersonaScreenBaseWindow persona;

    Super.DescendantAdded(descendant);

    if (descendant == None)
        return;

    persona = HXPersonaScreenBaseWindow(descendant);
    if (persona != None)
    {
        idx = FindPersonaScreenIndex(persona.Class);
        if (idx >= 0)
            LastPersonaTab = idx;
    }

    bIsModalScreen = DeusExBaseWindow(descendant) != None
                     && descendant.GetParent() == Self;
    if (radial != None && radial.bOpen && bIsModalScreen)
        radial.OnTopWindowPushed(descendant);

    if (activeNav != None)
        activeNav.OnScreenDescendantAdded(descendant);

    // Computer-pane screen swap inside an HXNetworkTerminal.
    if (HXComputerUIWindow(descendant) != None
        && HXNetworkTerminalNavController(activeNav) != None
        && activeNav.screen != None
        && activeNav.screen == descendant.GetParent())
    {
        HXNetworkTerminalNavController(activeNav).OnComputerScreenChanged(
            HXComputerUIWindow(descendant));
        return;
    }

    idx = FindNavIndex(descendant.Class);
    if (idx >= 0)
    {
        SwitchActiveNav(GetOrCreateNav(idx), descendant);
        return;
    }

    if (bIsModalScreen)
        SwitchActiveNav(None, None);
}

event DescendantRemoved(Window descendant)
{
    Super.DescendantRemoved(descendant);

    if (keyboard != None && keyboard.bOpen && keyboard.targetScreen == descendant)
        keyboard.ForceClose();

    if (activeNav != None && descendant != activeNav.screen)
        activeNav.OnScreenDescendantRemoved(descendant);

    if (activeNav != None && activeNav.screen == descendant)
    {
        if (keyboard != None && keyboard.bOpen)
            keyboard.ForceClose();
        SwitchActiveNav(None, None);
    }
}

function ClearWindowStackNoUnPauseGame()
{
    if (radial != None)
        radial.OnPreTravel();
    if (keyboard != None && keyboard.bOpen)
        keyboard.ForceClose();
    SwitchActiveNav(None, None);
    Super.ClearWindowStackNoUnPauseGame();
}

function Tick(float deltaSeconds)
{
    local float curX, curY;
    local Window topScreen;
    local MenuNavController topNav;

    Super.Tick(deltaSeconds);

    // Guard radial against stale actor refs across travel/disconnect.
    if (radial != None && radial.bOpen && (parentPawn == None || parentPawn.bDeleteMe))
        radial.OnPreTravel();

    topNav = FindTopmostModalNav(topScreen);

    if (topScreen != None && string(topScreen.Class) != lastDiagTopName)
    {
        class'HXControllerDebug'.static.NavLog(
            "DXC-NAV TICK-TOP topScreen=" $ string(topScreen.Class)
            $ " idx=" $ string(FindNavIndex(topScreen.Class))
            $ " hasNav=" $ string(topNav != None));
        lastDiagTopName = string(topScreen.Class);
    }
    else if (topScreen == None && lastDiagTopName != "None")
    {
        class'HXControllerDebug'.static.NavLog("DXC-NAV TICK-TOP topScreen=None");
        lastDiagTopName = "None";
    }

    SwitchActiveNav(topNav, topScreen);

    if (cursorMode == CM_Gamepad && activeNav != None)
    {
        GetCursorPos(curX, curY);
        if (curX != lastCursorX || curY != lastCursorY)
        {
            cursorMode = CM_Mouse;
            ShowCursor(True);
            Log("DXC-CURSOR mode=mouse (poll)");
        }
    }

    if (activeNav != None && activeNav.focused != None && !activeNav.IsFocusedLive())
        activeNav.OnFocusedDestroyed();

    if (activeNav != None && !activeNav.bFocusInitDone && activeNav.screen != None)
    {
        activeNav.InitFocus();
        if (activeNav.focused != None)
            activeNav.bFocusInitDone = true;
    }

    if (activeNav != None)
        activeNav.NavTick(deltaSeconds);
}

function bool IsGamepadCursorMode()
{
    return cursorMode == CM_Gamepad;
}

function NoticeGamepadActivity()
{
    if (cursorMode == CM_Mouse)
    {
        cursorMode = CM_Gamepad;
        HideCursorAndClearHover();
        Log("DXC-CURSOR mode=gamepad");
    }
}

function HideCursorAndClearHover()
{
    local Window top;
    ShowCursor(False);
    GetCursorPos(lastCursorX, lastCursorY);
    top = GetTopWindow();
    if (top != None)
        ClearHoverRecursive(top);
}

function ClearHoverRecursive(Window w)
{
    local Window child;
    if (w == None)
        return;
    w.MouseLeftWindow();
    child = w.GetTopChild();
    while (child != None)
    {
        ClearHoverRecursive(child);
        child = child.GetLowerSibling();
    }
}

event MouseMoved(float newX, float newY)
{
    if (cursorMode == CM_Gamepad)
    {
        cursorMode = CM_Mouse;
        ShowCursor(True);
        Log("DXC-CURSOR mode=mouse");
    }
    Super.MouseMoved(newX, newY);
}

event bool VirtualKeyPressed(EInputKey key, bool bRepeat)
{
    local int dx, dy;
    local byte bkey;
    local Window top;

    bkey = key;

    if ((bkey >= 200 && bkey <= 215) || (bkey >= 240 && bkey <= 243))
        NoticeGamepadActivity();

    // On-screen keyboard owns input while open.
    if (keyboard != None && keyboard.bOpen)
    {
        keyboard.HandleKey(key, bRepeat);
        if (!keyboard.bOpen && activeNav != None)
            activeNav.KeyboardClosed();
        return true;
    }

    // B (Joy2): cancel one level.
    if (key == IK_Joy2 && !bRepeat)
    {
        if (activeNav != None && activeNav.subDialogActive != '')
        {
            activeNav.HandleActivate(bkey);
            return true;
        }
        if (activeNav != None && !activeNav.AllowsMenuToggle())
        {
            activeNav.HandleActivate(bkey);
            return true;
        }

        top = GetTopWindow();
        if (HXPersonaScreenSkills(top) != None)
        {
            // Workaround for HXPersonaScreenSkills.VirtualKeyPressed omitting Super chain.
            HXPersonaScreenSkills(top).SaveSettings();
            PopWindow();
            return true;
        }
        if (top != None)
            top.VirtualKeyPressed(IK_Escape, false);
        return true;
    }

    // Back (Joy7): toggle persona menu.
    if (key == IK_Joy7 && !bRepeat)
    {
        if (activeNav != None && !activeNav.AllowsMenuToggle())
            return true;
        TogglePlayerMenuWindow();
        return true;
    }

    // Start (Joy8): close open menu or let controller claim it.
    if (key == IK_Joy8 && !bRepeat)
    {
        if (activeNav != None && activeNav.ConsumesStartButton())
        {
            activeNav.HandleActivate(bkey);
            return true;
        }
        if (activeNav != None && !activeNav.AllowsMenuToggle())
            return true;
        TogglePlayerMenuWindow();
        return true;
    }

    // LB/RB persona tab cycling.
    if (HXPersonaScreenBaseWindow(GetTopWindow()) != None
        && (activeNav == None || activeNav.subDialogActive == ''))
    {
        if (key == IK_Joy5 && !bRepeat)
        {
            ShowAdjacentPersonaScreen(-1);
            return true;
        }
        if (key == IK_Joy6 && !bRepeat)
        {
            ShowAdjacentPersonaScreen(+1);
            return true;
        }
    }

    // D-pad -> active controller.
    dx = 0; dy = 0;
    if      (key == IK_JoyPovUp)    dy = -1;
    else if (key == IK_JoyPovDown)  dy = +1;
    else if (key == IK_JoyPovLeft)  dx = -1;
    else if (key == IK_JoyPovRight) dx = +1;

    if ((dx != 0 || dy != 0) && activeNav != None)
    {
        if (bRepeat && !activeNav.bAllowRepeat)
            return true;
        if (activeNav.HandleDPad(dx, dy))
            return true;
    }

    // A/X/Y/LB/RB/LS/RS -> active controller.
    if (key == IK_Joy1 || key == IK_Joy3 || key == IK_Joy4 || key == IK_Joy10
        || key == IK_Joy5 || key == IK_Joy6 || key == IK_Joy9)
    {
        if (!bRepeat && activeNav != None && activeNav.HandleActivate(bkey))
            return true;
    }

    return Super.VirtualKeyPressed(key, bRepeat);
}

function Class<HXPersonaScreenBaseWindow> GetPersonaTabClass(int idx)
{
    switch (idx)
    {
        case 0: return ShowInventoryWindowClass;
        case 1: return ShowHealthWindowClass;
        case 2: return ShowAugmentationsWindowClass;
        case 3: return ShowSkillsWindowClass;
        case 4: return ShowGoalsWindowClass;
        case 5: return ShowConversationsWindowClass;
        case 6: return ShowImagesWindowClass;
        case 7: return ShowLogsWindowClass;
    }
    return None;
}

function int FindPersonaScreenIndex(Class c)
{
    local int i;
    local Class<HXPersonaScreenBaseWindow> tabCls;

    if (c == None)
        return -1;
    // Exclude MedBot screens from tab cycling.
    if (ClassIsChildOf(c, Class'HX.HXPersonaScreenAugmentationsMedBot')
        || ClassIsChildOf(c, Class'HX.HXPersonaScreenHealthMedBot'))
        return -1;
    for (i = 0; i < 8; i++)
    {
        tabCls = GetPersonaTabClass(i);
        if (tabCls != None && (tabCls == c || ClassIsChildOf(c, tabCls)))
            return i;
    }
    // Fallback check against base HX classes in case Show*WindowClass was overridden.
    if (ClassIsChildOf(c, Class'HX.HXPersonaScreenInventory'))     return 0;
    if (ClassIsChildOf(c, Class'HX.HXPersonaScreenHealth'))        return 1;
    if (ClassIsChildOf(c, Class'HX.HXPersonaScreenAugmentations')) return 2;
    if (ClassIsChildOf(c, Class'HX.HXPersonaScreenSkills'))        return 3;
    if (ClassIsChildOf(c, Class'HX.HXPersonaScreenGoals'))         return 4;
    if (ClassIsChildOf(c, Class'HX.HXPersonaScreenConversations')) return 5;
    if (ClassIsChildOf(c, Class'HX.HXPersonaScreenImages'))        return 6;
    if (ClassIsChildOf(c, Class'HX.HXPersonaScreenLogs'))          return 7;
    return -1;
}

function ShowAdjacentPersonaScreen(int direction)
{
    local HXPersonaScreenBaseWindow top;
    local int idx;
    local Class<HXPersonaScreenBaseWindow> nextClass;

    top = HXPersonaScreenBaseWindow(GetTopWindow());
    if (top == None)
        return;

    idx = FindPersonaScreenIndex(top.Class);
    if (idx < 0)
        return;

    idx = (idx + direction + 8) % 8;
    nextClass = GetPersonaTabClass(idx);
    if (nextClass == None)
        return;

    LastPersonaTab = idx;
    top.SaveSettings();
    InvokeUIScreen(nextClass);
}

function bool IsAnyUIForeground()
{
    local Window c;

    c = GetTopChild();
    while (c != None)
    {
        if (DeusExBaseWindow(c) != None)
            return true;
        c = c.GetLowerSibling();
    }
    return false;
}
