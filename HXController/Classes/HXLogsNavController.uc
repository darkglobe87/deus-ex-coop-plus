//=============================================================================
// HXLogsNavController — gamepad navigation for HXPersonaScreenLogs.
//=============================================================================
class HXLogsNavController extends MenuNavController;

const ScrollDeadzone  = 10.0;
const ScrollThreshold = 500.0;

var float scrollAccum;

function InitFocus()
{
    local HXPersonaScreenLogs s;
    local int firstRowId;

    focused = None;
    focusIndex = 0;
    scrollAccum = 0.0;

    s = HXPersonaScreenLogs(screen);
    if (s == None || s.lstLogs == None)
        return;
    if (s.lstLogs.GetNumRows() <= 0)
        return;

    firstRowId = s.lstLogs.IndexToRowId(0);
    s.lstLogs.SetRow(firstRowId, True, True);
    bFocusInitDone = True;
}

function bool HandleDPad(int dx, int dy)
{
    local HXPersonaScreenLogs s;
    local int prevRowId, newRowId, newIndex, numRows;

    if (dy == 0)
        return true;

    s = HXPersonaScreenLogs(screen);
    if (s == None || s.lstLogs == None)
        return true;

    numRows = s.lstLogs.GetNumRows();
    if (numRows <= 0)
        return true;

    prevRowId = s.lstLogs.GetFocusRow();

    if (dy > 0)
        s.lstLogs.MoveRow(MOVELIST_Down, True, True);
    else
        s.lstLogs.MoveRow(MOVELIST_Up, True, True);

    newRowId = s.lstLogs.GetFocusRow();

    if (newRowId == prevRowId)
    {
        if (dy > 0)
            s.lstLogs.MoveRow(MOVELIST_Home, True, True);
        else
            s.lstLogs.MoveRow(MOVELIST_End, True, True);

        newRowId = s.lstLogs.GetFocusRow();
    }

    newIndex = s.lstLogs.RowIdToIndex(newRowId);
    focusIndex = newIndex;
    focused = None;

    class'HXControllerDebug'.static.NavLog("DXC-NAV FOCUS logs row=" $ string(focusIndex));
    return true;
}

function bool HandleScroll(float ry)
{
    local HXPersonaScreenLogs s;

    s = HXPersonaScreenLogs(screen);
    if (s == None || s.winScroll == None)
        return false;

    if (Abs(ry) < ScrollDeadzone)
    {
        scrollAccum = 0.0;
        return false;
    }

    scrollAccum += ry;

    if (Abs(scrollAccum) < ScrollThreshold)
        return true;

    if (s.winScroll.vScale == None)
    {
        scrollAccum = 0.0;
        return false;
    }

    if (scrollAccum > 0.0)
        s.winScroll.vScale.MoveThumb(MOVETHUMB_StepUp);
    else
        s.winScroll.vScale.MoveThumb(MOVETHUMB_StepDown);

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
    AddHint("rs", "Scroll");
    AddHint("lb", "Prev tab");
    AddHint("rb", "Next tab");
    AddHint("b", "Close");
}

defaultproperties
{
    bAllowRepeat=True
}
