//=============================================================================
// HXConvNavController — gamepad navigation for HXPersonaScreenConversations.
//=============================================================================
class HXConvNavController extends MenuNavController;

const ScrollDeadzone  = 10.0;
const ScrollThreshold = 500.0;

var float scrollAccum;

function InitFocus()
{
    local HXPersonaScreenConversations s;
    local int firstRowId;

    focused = None;
    focusIndex = 0;
    scrollAccum = 0.0;

    s = HXPersonaScreenConversations(screen);
    if (s == None || s.lstCons == None)
        return;
    if (s.lstCons.GetNumRows() <= 0)
        return;

    firstRowId = s.lstCons.IndexToRowId(0);
    s.lstCons.SetRow(firstRowId, True, True);
    bFocusInitDone = True;
}

function bool HandleDPad(int dx, int dy)
{
    local HXPersonaScreenConversations s;
    local int prevRowId, newRowId, newIndex, numRows;

    if (dy == 0)
        return true;

    s = HXPersonaScreenConversations(screen);
    if (s == None || s.lstCons == None)
        return true;

    numRows = s.lstCons.GetNumRows();
    if (numRows <= 0)
        return true;

    prevRowId = s.lstCons.GetFocusRow();

    if (dy > 0)
        s.lstCons.MoveRow(MOVELIST_Down, True, True);
    else
        s.lstCons.MoveRow(MOVELIST_Up, True, True);

    newRowId = s.lstCons.GetFocusRow();

    if (newRowId == prevRowId)
    {
        if (dy > 0)
            s.lstCons.MoveRow(MOVELIST_Home, True, True);
        else
            s.lstCons.MoveRow(MOVELIST_End, True, True);

        newRowId = s.lstCons.GetFocusRow();
    }

    newIndex = s.lstCons.RowIdToIndex(newRowId);
    focusIndex = newIndex;
    focused = None;

    class'HXControllerDebug'.static.NavLog("DXC-NAV FOCUS conv row=" $ string(focusIndex));
    return true;
}

function bool HandleScroll(float ry)
{
    local HXPersonaScreenConversations s;
    local PersonaScrollAreaWindow winConScroll;

    s = HXPersonaScreenConversations(screen);
    if (s == None || s.conWindow == None)
        return false;

    if (Abs(ry) < ScrollDeadzone)
    {
        scrollAccum = 0.0;
        return false;
    }

    scrollAccum += ry;

    if (Abs(scrollAccum) < ScrollThreshold)
        return true;

    winConScroll = PersonaScrollAreaWindow(s.conWindow.GetParent().GetParent());
    if (winConScroll == None || winConScroll.vScale == None)
    {
        scrollAccum = 0.0;
        return false;
    }

    if (scrollAccum > 0.0)
        winConScroll.vScale.MoveThumb(MOVETHUMB_StepUp);
    else
        winConScroll.vScale.MoveThumb(MOVETHUMB_StepDown);

    scrollAccum = 0.0;
    return true;
}

function bool GetFocusedRect(out float x, out float y, out float w, out float h)
{
    return false;
}

function bool HandleActivate(byte button)
{
    return true;
}

function BuildHints()
{
    AddHint("dpad", "Browse");
    AddHint("rs", "Scroll text");
    AddHint("lb", "Prev tab");
    AddHint("rb", "Next tab");
    AddHint("b", "Close");
}

defaultproperties
{
    bAllowRepeat=True
}
