//=============================================================================
// HXConversationNavController — gamepad navigation for HX in-world
// conversations (HXConWindow, HXConWindowActive, HXConWindowActive2).
//
// HX multiplayer adaptation:
//   - Speech advance calls HXPlayerPawn(cw.player).ServerPlayNextConPlayEvent()
//     (since cw.conPlay is None on remote clients).
//   - Choice commit calls ConChoiceWindow(focused).PressButton(), which fires
//     HXConWindowActive.ButtonActivated -> ServerPlayConPlayChoice(idx).
//=============================================================================
class HXConversationNavController extends MenuNavController;

function Attach(Window s)
{
    Super.Attach(s);

    class'HXControllerDebug'.static.NavLog(
        "DXC-CONV ATTACH screen=" $ string(s.Class)
        $ " numChoices=" $ string(GetNumChoices()));
}

function Detach()
{
    if (screen != None)
    {
        class'HXControllerDebug'.static.NavLog(
            "DXC-CONV DETACH screen=" $ string(screen.Class));
    }
    Super.Detach();
}

function int GetNumChoices()
{
    local HXConWindowActive cwa;
    cwa = HXConWindowActive(screen);
    if (cwa == None)
        return 0;
    return cwa.numChoices;
}

function bool IsCinematic()
{
    local HXConWindow cw;
    cw = HXConWindow(screen);
    if (cw == None)
        return false;
    return cw.bForcePlay;
}

function bool IsChoiceMode()
{
    return GetNumChoices() > 0 && !IsCinematic();
}

function InitFocus()
{
    local HXConWindowActive cwa;

    cwa = HXConWindowActive(screen);
    if (cwa == None || cwa.numChoices <= 0)
    {
        focused = None;
        focusIndex = -1;
        return;
    }

    focusIndex = 0;
    focused = cwa.conChoices[0];
    ApplyChoiceHighlight();

    class'HXControllerDebug'.static.NavLog(
        "DXC-CONV INIT-FOCUS focusIndex=0 numChoices="
        $ string(cwa.numChoices));
}

function ApplyChoiceHighlight()
{
    local Window rootWin;
    local HXControllerRootWindow crw;
    local float cx, cy;

    if (focused == None)
        return;
    if (focused.width <= 0 || focused.height <= 0)
        return;

    rootWin = focused.GetRootWindow();
    if (rootWin == None)
        return;

    focused.ConvertCoordinates(focused,
        focused.width * 0.5, focused.height * 0.5,
        rootWin, cx, cy);

    rootWin.SetCursorPos(cx, cy);

    crw = HXControllerRootWindow(rootWin);
    if (crw != None)
    {
        crw.lastCursorX = cx;
        crw.lastCursorY = cy;
    }
}

function bool HandleDPad(int dx, int dy)
{
    local HXConWindowActive cwa;
    local int n, oldIndex;

    if (IsCinematic())
        return true;

    if (!IsChoiceMode())
        return true;

    if (dy == 0)
        return true;

    cwa = HXConWindowActive(screen);
    n = cwa.numChoices;
    if (n <= 0)
        return true;

    oldIndex = focusIndex;
    focusIndex = (focusIndex + dy + n) % n;
    focused = cwa.conChoices[focusIndex];
    ApplyChoiceHighlight();

    class'HXControllerDebug'.static.NavLog(
        "DXC-CONV DPAD dy=" $ string(dy)
        $ " focusIndex=" $ string(oldIndex) $ "->" $ string(focusIndex));
    return true;
}

function bool HandleActivate(byte button)
{
    local HXConWindow cw;
    local HXConWindowActive cwa;
    local HXPlayerPawn hxp;
    local int committedIndex;

    if (button != 200 && button != 201)
        return true;

    cw = HXConWindow(screen);
    if (cw == None)
        return true;

    cwa = HXConWindowActive(screen);
    if (cwa != None && cwa.bRestrictInput)
        return true;

    if (cw.bForcePlay)
    {
        if (cwa != None)
        {
            cwa.AbortCinematicConvo();
            class'HXControllerDebug'.static.NavLog("DXC-CONV CINEMATIC-ABORT");
        }
        return true;
    }

    if (cwa != None && cwa.numChoices > 0)
    {
        if (button == 200)
        {
            if (focused != None && ConChoiceWindow(focused) != None)
            {
                committedIndex = focusIndex;
                ConChoiceWindow(focused).PressButton();
                focused = None;
                focusIndex = -1;
                class'HXControllerDebug'.static.NavLog(
                    "DXC-CONV COMMIT focusIndex=" $ string(committedIndex));
            }
            return true;
        }
        class'HXControllerDebug'.static.NavLog("DXC-CONV B-NOOP");
        return true;
    }

    // Speech mode: advance via HXPlayerPawn replicated RPC (works on host & client).
    hxp = HXPlayerPawn(cw.player);
    if (hxp != None)
    {
        hxp.ServerPlayNextConPlayEvent();
        class'HXControllerDebug'.static.NavLog(
            "DXC-CONV ADVANCE btn=" $ string(button));
    }
    else if (cw.conPlay != None)
    {
        cw.conPlay.PlayNextEvent();
    }
    return true;
}

function OnScreenDescendantRemoved(Window descendant)
{
    if (ConChoiceWindow(descendant) == None)
        return;
    focused = None;
    focusIndex = -1;
    bFocusInitDone = false;
    class'HXControllerDebug'.static.NavLog("DXC-CONV CHOICE-LIST-INVALIDATE");
}

function bool AllowsMenuToggle()
{
    return false;
}

function bool GetFocusedRect(out float x, out float y, out float w, out float h)
{
    return false;
}

function BuildHints()
{
    if (IsCinematic())
    {
        AddHint("b", "Skip");
        return;
    }
    if (IsChoiceMode())
    {
        AddHint("a", "Select");
        return;
    }
    AddHint("a", "Skip");
}

defaultproperties
{
    bAllowRepeat=False
    hintPlacement=ScreenTopRight
}
