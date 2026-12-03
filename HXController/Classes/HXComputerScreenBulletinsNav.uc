//=============================================================================
// HXComputerScreenBulletinsNav — sub-controller for HXComputerScreenBulletins.
//=============================================================================
class HXComputerScreenBulletinsNav extends ComputerScreenNavSub;

const ROW_LIST       = 0;
const ROW_ACTIONBAR  = 1;

const ScrollDeadzone  = 10.0;
const ScrollThreshold = 500.0;

var int rowIndex;
var int actionBarIndex;
var MenuUIActionButtonWindow barBtns[5];
var int barCount;
var float scrollAccum;

function OnEnter(HXComputerUIWindow s)
{
    local HXComputerScreenBulletins bScr;
    local int firstRowId;

    Super.OnEnter(s);

    bScr = HXComputerScreenBulletins(s);
    if (bScr == None)
        return;
    if (bScr.lstBulletins == None || bScr.winButtonBar == None)
        return;

    class'ComputerButtonBarNav'.static.CollectButtons(
        bScr.winButtonBar, barBtns, barCount);

    if (bScr.lstBulletins.GetNumRows() > 0)
    {
        rowIndex = ROW_LIST;
        focusIndex = 0;
        focused = bScr.lstBulletins;
        firstRowId = bScr.lstBulletins.IndexToRowId(0);
        bScr.lstBulletins.SetRow(firstRowId, True, True);
    }
    else
    {
        rowIndex = ROW_ACTIONBAR;
        actionBarIndex = class'ComputerButtonBarNav'.static.FindPrimaryIndex(
            bScr.winButtonBar, barBtns, barCount, bScr.ButtonLabelLogout);
        if (actionBarIndex < 0)
            actionBarIndex = 0;
        if (actionBarIndex < barCount)
            SetFocus(barBtns[actionBarIndex]);
        focusIndex = ROW_ACTIONBAR;
    }
}

function bool HandleDPad(int dx, int dy)
{
    local HXComputerScreenBulletins bScr;
    local int prevRowId, newRowId;

    bScr = HXComputerScreenBulletins(screen);
    if (bScr == None)
        return true;

    if (dy == 0 && rowIndex == ROW_ACTIONBAR && dx != 0)
    {
        if (dx < 0)
            actionBarIndex = class'ComputerButtonBarNav'.static.MoveLeft(
                barBtns, barCount, actionBarIndex);
        else
            actionBarIndex = class'ComputerButtonBarNav'.static.MoveRight(
                barBtns, barCount, actionBarIndex);
        if (actionBarIndex < barCount)
            SetFocus(barBtns[actionBarIndex]);
        return true;
    }

    if (dy == 0)
        return true;

    if (rowIndex == ROW_LIST && bScr.lstBulletins != None)
    {
        prevRowId = bScr.lstBulletins.GetFocusRow();
        if (dy > 0)
            bScr.lstBulletins.MoveRow(MOVELIST_Down, True, True);
        else
            bScr.lstBulletins.MoveRow(MOVELIST_Up, True, True);
        newRowId = bScr.lstBulletins.GetFocusRow();
        if (newRowId == prevRowId)
        {
            if (dy > 0)
                newRowId = bScr.lstBulletins.IndexToRowId(0);
            else
                newRowId = bScr.lstBulletins.IndexToRowId(
                    bScr.lstBulletins.GetNumRows() - 1);
            bScr.lstBulletins.SetRow(newRowId, True, True);
        }
        return true;
    }

    return true;
}

function bool HandleActivate(byte button)
{
    local HXComputerScreenBulletins bScr;

    if (button == 202)
    {
        bScr = HXComputerScreenBulletins(screen);
        if (bScr != None && bScr.btnSpecial != None && bScr.btnSpecial.bIsSensitive)
            bScr.btnSpecial.PressButton();
        return true;
    }

    if (button != 200)
        return true;

    if (rowIndex == ROW_LIST)
        return true;

    if (rowIndex == ROW_ACTIONBAR
        && focused != None
        && MenuUIActionButtonWindow(focused) != None
        && focused.bIsSensitive)
    {
        MenuUIActionButtonWindow(focused).PressButton();
    }
    return true;
}

function bool GetFocusedRect(out float x, out float y, out float w, out float h)
{
    if (rowIndex == ROW_LIST && focused != None)
        return Super(ComputerScreenNavSub).GetFocusedRect(x, y, w, h);
    if (rowIndex == ROW_ACTIONBAR)
        return false;
    return false;
}

function bool HandleScroll(float ry)
{
    local HXComputerScreenBulletins bScr;
    local MenuUIScrollAreaWindow winScroll;

    bScr = HXComputerScreenBulletins(screen);
    if (bScr == None || bScr.winBulletin == None)
        return false;

    if (Abs(ry) < ScrollDeadzone)
    {
        scrollAccum = 0.0;
        return false;
    }

    scrollAccum += ry;
    if (Abs(scrollAccum) < ScrollThreshold)
        return true;

    winScroll = MenuUIScrollAreaWindow(bScr.winBulletin.GetParent().GetParent());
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

function ClearAxisCache()
{
    scrollAccum = 0.0;
}

function bool BuildHints(MenuNavController nav)
{
    local HXComputerScreenBulletins bScr;

    bScr = HXComputerScreenBulletins(screen);
    if (bScr != None && bScr.btnSpecial != None)
        nav.AddHint("x", "Special");
    nav.AddHint("rs", "Scroll text");
    return false;
}
