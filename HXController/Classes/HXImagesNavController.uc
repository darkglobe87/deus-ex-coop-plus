//=============================================================================
// HXImagesNavController — gamepad navigation for HXPersonaScreenImages.
//=============================================================================
class HXImagesNavController extends MenuNavController;

function InitFocus()
{
    local HXPersonaScreenImages s;
    local int firstRowId;

    focused = None;
    focusIndex = 0;

    s = HXPersonaScreenImages(screen);
    if (s == None || s.lstImages == None)
        return;
    if (s.lstImages.GetNumRows() <= 0)
        return;

    firstRowId = s.lstImages.IndexToRowId(0);
    s.lstImages.SetRow(firstRowId, True, True);
    bFocusInitDone = True;
}

function bool HandleDPad(int dx, int dy)
{
    local HXPersonaScreenImages s;
    local int prevRowId, newRowId, newIndex, numRows;

    if (dy == 0)
        return true;

    s = HXPersonaScreenImages(screen);
    if (s == None || s.lstImages == None)
        return true;

    numRows = s.lstImages.GetNumRows();
    if (numRows <= 0)
        return true;

    prevRowId = s.lstImages.GetFocusRow();

    if (dy > 0)
        s.lstImages.MoveRow(MOVELIST_Down, True, True);
    else
        s.lstImages.MoveRow(MOVELIST_Up, True, True);

    newRowId = s.lstImages.GetFocusRow();

    if (newRowId == prevRowId)
    {
        if (dy > 0)
            s.lstImages.MoveRow(MOVELIST_Home, True, True);
        else
            s.lstImages.MoveRow(MOVELIST_End, True, True);

        newRowId = s.lstImages.GetFocusRow();
    }

    newIndex = s.lstImages.RowIdToIndex(newRowId);
    focusIndex = newIndex;
    focused = None;

    class'HXControllerDebug'.static.NavLog("DXC-NAV FOCUS images row=" $ string(focusIndex));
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
    AddHint("lb", "Prev tab");
    AddHint("rb", "Next tab");
    AddHint("b", "Close");
}

defaultproperties
{
    bAllowRepeat=True
}
