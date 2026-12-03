//=============================================================================
// HXNetworkTerminalNavController — gamepad nav dispatcher for HX in-world
// network terminals (HXNetworkTerminal*, HXFixNetworkTerminal*).
//=============================================================================
class HXNetworkTerminalNavController extends MenuNavController;

var Class<HXComputerUIWindow>   subKeys[16];
var Class<ComputerScreenNavSub> subClasses[16];
var ComputerScreenNavSub        subInstances[16];

var ComputerScreenNavSub activeSub;

const PANE_COMPUTER     = 0;
const PANE_HACK         = 1;
const PANE_HACKACCOUNTS = 2;

var int activePane;

var Window paneHackFocused;
var Window paneAccountsFocused;
var int    paneAccountsRowKind;

function Attach(Window s)
{
    local HXNetworkTerminal nt;

    Super.Attach(s);
    activePane = PANE_COMPUTER;
    paneHackFocused = None;
    paneAccountsFocused = None;
    paneAccountsRowKind = 0;
    class'HXControllerDebug'.static.NavLog(
        "DXC-TERM ATTACH terminal=" $ string(s.Class));

    nt = HXNetworkTerminal(s);
    if (nt != None && nt.WinComputer != None)
        OnComputerScreenChanged(nt.WinComputer);
}

function Detach()
{
    if (screen != None)
        class'HXControllerDebug'.static.NavLog(
            "DXC-TERM DETACH terminal=" $ string(screen.Class));

    if (activeSub != None)
    {
        activeSub.ClearAxisCache();
        activeSub.OnLeave();
        activeSub = None;
    }

    Super.Detach();
}

function bool AllowsMenuToggle()
{
    return false;
}

function NavTick(float deltaSeconds)
{
    local HXNetworkTerminal nt;

    nt = HXNetworkTerminal(screen);
    if (nt == None)
        return;

    if (activePane != PANE_COMPUTER && !IsPanePresent(activePane))
    {
        class'HXControllerDebug'.static.NavLog(
            "DXC-TERM PANE-AUTO-FALLBACK pane=" $ string(activePane));
        activePane = PANE_COMPUTER;
    }

    if (nt.WinComputer == None && activeSub != None)
    {
        activeSub.ClearAxisCache();
        activeSub.OnLeave();
        activeSub = None;
    }

    if (activeSub != None && activeSub.focused == None && activeSub.screen != None)
        activeSub.OnEnter(activeSub.screen);

    if (activeSub != None)
        activeSub.OnTick(deltaSeconds);
}

function OnComputerScreenChanged(HXComputerUIWindow newScreen)
{
    if (newScreen == None)
        return;

    class'HXControllerDebug'.static.NavLog(
        "DXC-TERM SCREEN-CHANGED to=" $ string(newScreen.Class));

    if (activePane != PANE_COMPUTER)
    {
        class'HXControllerDebug'.static.NavLog(
            "DXC-TERM PANE-RESET-ON-SWAP pane=" $ string(activePane));
        activePane = PANE_COMPUTER;
    }

    if (activeSub != None)
    {
        activeSub.ClearAxisCache();
        activeSub.OnLeave();
    }

    activeSub = LookupOrCreateSub(newScreen.Class);
    if (activeSub != None)
        activeSub.OnEnter(newScreen);
}

// Subclass-aware lookup so HXFix subclasses also match cleanly.
function int FindSubIndex(Class<HXComputerUIWindow> screenClass)
{
    local int i, bestIdx;
    if (screenClass == None)
        return -1;
    bestIdx = -1;
    for (i = 0; i < ArrayCount(subKeys); i++)
    {
        if (subKeys[i] == screenClass)
            return i;
        if (subKeys[i] != None && ClassIsChildOf(screenClass, subKeys[i]))
        {
            if (bestIdx < 0 || ClassIsChildOf(subKeys[i], subKeys[bestIdx]))
                bestIdx = i;
        }
    }
    return bestIdx;
}

function ComputerScreenNavSub LookupOrCreateSub(Class<HXComputerUIWindow> screenClass)
{
    local int idx;

    idx = FindSubIndex(screenClass);
    if (idx < 0)
        return None;
    if (subInstances[idx] == None && subClasses[idx] != None)
        subInstances[idx] = new(None) subClasses[idx];
    return subInstances[idx];
}

function bool IsPanePresent(int pane)
{
    local HXNetworkTerminal nt;

    nt = HXNetworkTerminal(screen);
    if (nt == None)
        return false;

    if (pane == PANE_COMPUTER)
        return nt.WinComputer != None;
    if (pane == PANE_HACK)
        return nt.WinHack != None;
    if (pane == PANE_HACKACCOUNTS)
        return nt.WinHackAccounts != None;
    return false;
}

function int CyclePane(int from, int direction)
{
    local int cur, i;
    cur = from;
    for (i = 0; i < 3; i++)
    {
        cur = (cur + direction + 3) % 3;
        if (IsPanePresent(cur))
            return cur;
    }
    return PANE_COMPUTER;
}

function SwitchPane(int newPane)
{
    local HXNetworkTerminal nt;
    local int oldPane;
    if (newPane == activePane)
        return;
    oldPane = activePane;
    activePane = newPane;
    if (newPane != PANE_COMPUTER && activeSub != None)
        activeSub.ClearAxisCache();

    nt = HXNetworkTerminal(screen);
    if (newPane == PANE_HACK && nt != None && nt.WinHack != None)
    {
        paneHackFocused = nt.WinHack.btnHack;
        nt.WinHack.SetFocusWindow(paneHackFocused);
    }
    else if (newPane == PANE_HACKACCOUNTS && nt != None && nt.WinHackAccounts != None)
    {
        paneAccountsFocused = nt.WinHackAccounts.lstAccounts;
        paneAccountsRowKind = 0;
    }

    class'HXControllerDebug'.static.NavLog(
        "DXC-TERM PANE-SWITCH from=" $ string(oldPane) $ " to=" $ string(newPane));
}

function bool HandleDPad(int dx, int dy)
{
    if (activePane == PANE_COMPUTER)
    {
        if (activeSub != None)
            return activeSub.HandleDPad(dx, dy);
        return true;
    }
    if (activePane == PANE_HACK)
        return true;
    if (activePane == PANE_HACKACCOUNTS)
        return HandleHackAccountsDPad(dx, dy);
    return true;
}

function bool HandleHackAccountsDPad(int dx, int dy)
{
    local HXNetworkTerminal nt;
    local HXComputerScreenHackAccounts ha;
    local int prevRowId, newRowId;

    nt = HXNetworkTerminal(screen);
    if (nt == None || nt.WinHackAccounts == None)
        return true;
    ha = nt.WinHackAccounts;

    if (dy == 0)
        return true;

    if (paneAccountsRowKind == 0 && ha.lstAccounts != None)
    {
        prevRowId = ha.lstAccounts.GetFocusRow();
        if (dy > 0)
            ha.lstAccounts.MoveRow(MOVELIST_Down, True, True);
        else
            ha.lstAccounts.MoveRow(MOVELIST_Up, True, True);
        newRowId = ha.lstAccounts.GetFocusRow();
        if (newRowId == prevRowId)
        {
            paneAccountsRowKind = 1;
            paneAccountsFocused = ha.btnChangeAccount;
            if (ha.btnChangeAccount != None)
                ha.SetFocusWindow(ha.btnChangeAccount);
        }
        return true;
    }

    if (paneAccountsRowKind == 1)
    {
        paneAccountsRowKind = 0;
        paneAccountsFocused = ha.lstAccounts;
        if (ha.lstAccounts != None)
            ha.SetFocusWindow(ha.lstAccounts);
        return true;
    }
    return true;
}

function bool HandleHackAccountsActivate(byte button)
{
    local HXNetworkTerminal nt;
    local HXComputerScreenHackAccounts ha;

    if (button != 200)
        return true;

    nt = HXNetworkTerminal(screen);
    if (nt == None || nt.WinHackAccounts == None)
        return true;
    ha = nt.WinHackAccounts;

    if (paneAccountsRowKind == 0)
    {
        ha.ChangeSelectedAccount();
        class'HXControllerDebug'.static.NavLog("DXC-TERM HACKACCOUNTS-LIST-ACTIVATE");
    }
    else if (paneAccountsRowKind == 1 && ha.btnChangeAccount != None && ha.btnChangeAccount.bIsSensitive)
    {
        ha.btnChangeAccount.PressButton();
        class'HXControllerDebug'.static.NavLog("DXC-TERM HACKACCOUNTS-BTN-ACTIVATE");
    }
    return true;
}

function bool HandleActivate(byte button)
{
    local HXNetworkTerminal nt;
    local Window winComp;

    if (button == 201)
    {
        if (activePane != PANE_COMPUTER)
        {
            SwitchPane(PANE_COMPUTER);
            return true;
        }
        nt = HXNetworkTerminal(screen);
        if (nt == None)
            return true;
        winComp = nt.WinComputer;
        if (winComp != None)
        {
            class'HXControllerDebug'.static.NavLog(
                "DXC-TERM B-ESCAPE screen=" $ string(winComp.Class));
            winComp.VirtualKeyPressed(IK_Escape, false);
        }
        return true;
    }

    if (button == 204)
    {
        SwitchPane(CyclePane(activePane, -1));
        return true;
    }
    if (button == 205)
    {
        SwitchPane(CyclePane(activePane, +1));
        return true;
    }

    if (activePane == PANE_COMPUTER)
    {
        if (activeSub != None)
            return activeSub.HandleActivate(button);
        return true;
    }
    if (activePane == PANE_HACK)
    {
        if (button == 200
            && paneHackFocused != None
            && paneHackFocused.bIsSensitive
            && PersonaActionButtonWindow(paneHackFocused) != None)
        {
            class'HXControllerDebug'.static.NavLog(
                "DXC-TERM HACK-PRESS label=" $ PersonaActionButtonWindow(paneHackFocused).buttonText);
            PersonaActionButtonWindow(paneHackFocused).PressButton();
        }
        return true;
    }
    if (activePane == PANE_HACKACCOUNTS)
        return HandleHackAccountsActivate(button);
    return true;
}

function bool HandleScroll(float v)
{
    if (activePane == PANE_COMPUTER && activeSub != None)
        return activeSub.HandleScroll(v);
    return false;
}

function bool HandleScrollX(float v)
{
    if (activePane == PANE_COMPUTER && activeSub != None)
        return activeSub.HandleScrollX(v);
    return false;
}

function bool HandleTrigger(int side, float value)
{
    if (activePane == PANE_COMPUTER && activeSub != None)
        return activeSub.HandleTrigger(side, value);
    return false;
}

function bool GetFocusedRect(out float x, out float y, out float w, out float h)
{
    local HXNetworkTerminal nt;
    local Window w_focus;
    local float lx, ly;
    local Window rootWin;

    if (activePane == PANE_COMPUTER)
    {
        if (activeSub != None)
            return activeSub.GetFocusedRect(x, y, w, h);
        return false;
    }

    if (activePane == PANE_HACK)
        return false;

    if (activePane == PANE_HACKACCOUNTS)
    {
        if (paneAccountsRowKind == 1)
            return false;
        nt = HXNetworkTerminal(screen);
        if (nt == None || nt.WinHackAccounts == None || nt.WinHackAccounts.lstAccounts == None)
            return false;
        w_focus = nt.WinHackAccounts.lstAccounts;
        rootWin = w_focus.GetRootWindow();
        if (rootWin == None)
            return false;
        lx = 0;
        ly = 0;
        w_focus.ConvertCoordinates(w_focus, lx, ly, rootWin, x, y);
        w = w_focus.width;
        h = w_focus.height;
        return true;
    }
    return false;
}

function BuildHints()
{
    if (activePane == PANE_COMPUTER && activeSub != None
        && activeSub.BuildHints(Self))
        return;

    AddHint("a", "Select");
    if (IsPanePresent(PANE_HACK) || IsPanePresent(PANE_HACKACCOUNTS))
    {
        AddHint("lb", "Prev pane");
        AddHint("rb", "Next pane");
    }
    AddHint("b", "Back");
}

defaultproperties
{
    bAllowRepeat=True

    subKeys(0)=Class'HX.HXComputerScreenLogin'
    subClasses(0)=Class'HXController.HXComputerScreenLoginNav'

    subKeys(1)=Class'HX.HXComputerScreenATM'
    subClasses(1)=Class'HXController.HXComputerScreenATMLoginNav'

    subKeys(2)=Class'HX.HXComputerScreenATMWithdraw'
    subClasses(2)=Class'HXController.HXComputerScreenATMWithdrawNav'

    subKeys(3)=Class'HX.HXComputerScreenATMDisabled'
    subClasses(3)=Class'HXController.HXComputerScreenATMDisabledNav'

    subKeys(4)=Class'HX.HXComputerScreenBulletins'
    subClasses(4)=Class'HXController.HXComputerScreenBulletinsNav'

    subKeys(5)=Class'HX.HXComputerScreenEmail'
    subClasses(5)=Class'HXController.HXComputerScreenEmailNav'

    subKeys(6)=Class'HX.HXComputerScreenSpecialOptions'
    subClasses(6)=Class'HXController.HXComputerScreenSpecialOptionsNav'

    subKeys(7)=Class'HX.HXComputerScreenSecurity'
    subClasses(7)=Class'HXController.HXComputerScreenSecurityNav'
}
