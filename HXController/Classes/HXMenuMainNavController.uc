//=============================================================================
// HXMenuMainNavController — D-pad navigation for HXMenuUIMenuWindow subclasses
// (HXMenuMain, HXMenuSettings, HXControllerMenuSettings).
//
// HXMenuUIMenuWindow stores its buttons in ButtonWindows[10]
// (HXMenuUIMenuButtonWindow, subclass of HXMenuUIBorderButtonWindow).
//=============================================================================
class HXMenuMainNavController extends MenuNavController;

function InitFocus()
{
    local HXMenuUIMenuWindow m;
    local int i;

    m = HXMenuUIMenuWindow(screen);
    if (m == None)
        return;

    focused = None;
    focusIndex = -1;

    for (i = 0; i < ArrayCount(m.ButtonWindows); i++)
    {
        if (m.ButtonWindows[i] != None
            && m.ButtonWindows[i].bIsSensitive
            && m.ButtonWindows[i].IsFocusWindow())
        {
            focusIndex = i;
            SetFocus(m.ButtonWindows[i]);
            return;
        }
    }

    for (i = 0; i < ArrayCount(m.ButtonWindows); i++)
    {
        if (m.ButtonWindows[i] != None && m.ButtonWindows[i].bIsSensitive)
        {
            focusIndex = i;
            SetFocus(m.ButtonWindows[i]);
            return;
        }
    }
}

function bool HandleDPad(int dx, int dy)
{
    local HXMenuUIMenuWindow m;
    local int step, newIdx, i, count, curIdx;

    if (dy == 0)
        return true;

    m = HXMenuUIMenuWindow(screen);
    if (m == None)
        return true;

    count = ArrayCount(m.ButtonWindows);
    if (count == 0)
        return true;

    curIdx = focusIndex;
    for (i = 0; i < count; i++)
    {
        if (m.ButtonWindows[i] != None && m.ButtonWindows[i].IsFocusWindow())
        {
            curIdx = i;
            break;
        }
    }

    if (dy > 0) step = 1; else step = -1;
    newIdx = curIdx;
    for (i = 0; i < count; i++)
    {
        newIdx = (newIdx + step + count) % count;
        if (m.ButtonWindows[newIdx] != None && m.ButtonWindows[newIdx].bIsSensitive)
        {
            focusIndex = newIdx;
            SetFocus(m.ButtonWindows[newIdx]);
            class'HXControllerDebug'.static.NavLog(
                "DXC-NAV FOCUS hxmenumain idx=" $ string(focusIndex));
            return true;
        }
    }
    return true;
}

function bool HandleActivate(byte button)
{
    if (button != 200)
        return true;

    if (focused == None || !focused.bIsSensitive)
        return true;

    ButtonWindow(focused).PressButton();
    return true;
}

function BuildHints()
{
    AddHint("a", "Select");
    AddHint("b", "Back");
}

defaultproperties
{
    bAllowRepeat=True
}
