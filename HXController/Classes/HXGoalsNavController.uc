//=============================================================================
// HXGoalsNavController — gamepad navigation for HXPersonaScreenGoals.
//=============================================================================
class HXGoalsNavController extends MenuNavController;

const ScrollDeadzone  = 10.0;
const ScrollThreshold = 500.0;

var float scrollAccum;

function Window TargetWindow(int idx)
{
    local HXPersonaScreenGoals s;

    s = HXPersonaScreenGoals(screen);
    if (s == None)
        return None;

    if (idx == 0)
    {
        if (s.winGoals == None)
            return None;
        return s.winGoals.GetParent().GetParent();
    }
    if (idx == 1)
        return s.chkShowCompletedGoals;
    if (idx == 2)
    {
        if (s.winNotes == None)
            return None;
        return s.winNotes.GetParent().GetParent();
    }
    return None;
}

function InitFocus()
{
    scrollAccum = 0.0;
    focusIndex = 0;
    focused = TargetWindow(0);
}

function bool HandleDPad(int dx, int dy)
{
    local Window w;

    if (dy == 0)
        return true;

    focusIndex = (focusIndex + dy + 3) % 3;
    scrollAccum = 0.0;

    w = TargetWindow(focusIndex);
    if (w != None)
        focused = w;

    class'HXControllerDebug'.static.NavLog(
        "DXC-NAV FOCUS goals idx=" $ string(focusIndex));
    return true;
}

function bool HandleScroll(float ry)
{
    local HXPersonaScreenGoals s;
    local PersonaScrollAreaWindow winScroll;
    local TileWindow target;

    s = HXPersonaScreenGoals(screen);
    if (s == None)
        return false;

    if (focusIndex == 0)
        target = s.winGoals;
    else if (focusIndex == 2)
        target = s.winNotes;
    else
        return false;

    if (target == None)
        return false;

    if (Abs(ry) < ScrollDeadzone)
    {
        scrollAccum = 0.0;
        return false;
    }

    scrollAccum += ry;
    if (Abs(scrollAccum) < ScrollThreshold)
        return true;

    winScroll = PersonaScrollAreaWindow(target.GetParent().GetParent());
    if (winScroll == None || winScroll.vScale == None)
    {
        scrollAccum = 0.0;
        return false;
    }

    if (scrollAccum > 0.0)
        winScroll.vScale.MoveThumb(MOVETHUMB_StepUp);
    else
        winScroll.vScale.MoveThumb(MOVETHUMB_StepDown);

    scrollAccum = 0.0;
    return true;
}

function bool HandleActivate(byte button)
{
    local HXPersonaScreenGoals s;

    if (button == 200 && focusIndex == 1)
    {
        s = HXPersonaScreenGoals(screen);
        if (s != None && s.chkShowCompletedGoals != None
            && s.chkShowCompletedGoals.bIsSensitive)
            s.chkShowCompletedGoals.PressButton();
    }
    return true;
}

function BuildHints()
{
    AddHint("dpad", "Switch area");
    if (focusIndex == 1)
        AddHint("a", "Toggle");
    else
        AddHint("rs", "Scroll");
    AddHint("lb", "Prev tab");
    AddHint("rb", "Next tab");
    AddHint("b", "Close");
}

defaultproperties
{
    bAllowRepeat=False
}
