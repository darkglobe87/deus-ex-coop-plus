//=============================================================================
// HXHealthNavController — per-region Heal buttons + Heal All for
// HXPersonaScreenHealth.
//=============================================================================
class HXHealthNavController extends MenuNavController;

var byte upTarget[7];
var byte downTarget[7];
var byte leftTarget[7];
var byte rightTarget[7];

function ApplyFocus()
{
    local HXPersonaScreenHealth s;

    s = HXPersonaScreenHealth(screen);
    if (s == None)
        return;

    if (focusIndex == 6)   // Heal All
    {
        SetFocus(s.btnHealAll);
        return;
    }

    if (s.regionWindows[focusIndex] != None)
        SetFocus(s.regionWindows[focusIndex].btnHeal);

    if (s.partButtons[focusIndex] != None && s.partButtons[focusIndex].bIsSensitive)
        s.partButtons[focusIndex].PressButton();
}

function InitFocus()
{
    if (HXPersonaScreenHealth(screen) == None)
        return;
    focusIndex = 0;
    ApplyFocus();
}

function bool HandleDPad(int dx, int dy)
{
    local int target;

    if (HXPersonaScreenHealth(screen) == None)
        return true;
    if (focusIndex < 0 || focusIndex > 6)
        return true;

    target = focusIndex;
    if (dy > 0)
        target = downTarget[focusIndex];
    else if (dy < 0)
        target = upTarget[focusIndex];
    else if (dx > 0)
        target = rightTarget[focusIndex];
    else if (dx < 0)
        target = leftTarget[focusIndex];

    if (target == focusIndex)
        return true;

    focusIndex = target;
    ApplyFocus();
    class'HXControllerDebug'.static.NavLog("DXC-NAV FOCUS heal=" $ string(focusIndex));
    return true;
}

function bool HandleActivate(byte button)
{
    local HXPersonaScreenHealth s;

    if (button == 202)   // X: Heal All from anywhere
    {
        s = HXPersonaScreenHealth(screen);
        if (s != None && s.btnHealAll != None && s.btnHealAll.bIsSensitive)
            s.btnHealAll.PressButton();
        return true;
    }

    if (button != 200)
        return true;
    if (focused != None && ButtonWindow(focused) != None && focused.bIsSensitive)
        ButtonWindow(focused).PressButton();
    return true;
}

function BuildHints()
{
    AddHint("a", "Heal");
    AddHint("x", "Heal All");
    AddHint("lb", "Prev tab");
    AddHint("rb", "Next tab");
    AddHint("b", "Close");
}

defaultproperties
{
    upTarget(0)=6
    upTarget(1)=0
    upTarget(2)=0
    upTarget(3)=0
    upTarget(4)=2
    upTarget(5)=3
    upTarget(6)=4
    downTarget(0)=1
    downTarget(1)=4
    downTarget(2)=4
    downTarget(3)=5
    downTarget(4)=6
    downTarget(5)=6
    downTarget(6)=0
    leftTarget(0)=0
    leftTarget(1)=2
    leftTarget(2)=3
    leftTarget(3)=1
    leftTarget(4)=5
    leftTarget(5)=4
    leftTarget(6)=6
    rightTarget(0)=0
    rightTarget(1)=3
    rightTarget(2)=1
    rightTarget(3)=2
    rightTarget(4)=5
    rightTarget(5)=4
    rightTarget(6)=6
}
