//=============================================================================
// HXComputerScreenEmailNav — sub-controller for HXComputerScreenEmail.
//=============================================================================
class HXComputerScreenEmailNav extends ComputerScreenNavSub;

const ROW_HEADERS    = 0;
const ROW_LIST       = 1;
const ROW_ACTIONBAR  = 2;
const NUM_ROWS       = 3;

const HEADER_FROM    = 0;
const HEADER_SUBJECT = 1;

const ScrollDeadzone  = 10.0;
const ScrollThreshold = 500.0;

var int rowIndex;
var int headerIndex;
var int actionBarIndex;
var MenuUIActionButtonWindow barBtns[5];
var int barCount;
var float scrollAccum;

function OnEnter(HXComputerUIWindow s)
{
    local HXComputerScreenEmail eScr;
    local int firstRowId;

    Super.OnEnter(s);

    eScr = HXComputerScreenEmail(s);
    if (eScr == None)
        return;
    if (eScr.btnHeaderFrom == None || eScr.lstEmail == None || eScr.winButtonBar == None)
        return;

    class'ComputerButtonBarNav'.static.CollectButtons(
        eScr.winButtonBar, barBtns, barCount);

    if (eScr.lstEmail.GetNumRows() > 0)
    {
        rowIndex = ROW_LIST;
        focusIndex = 0;
        focused = eScr.lstEmail;
        firstRowId = eScr.lstEmail.IndexToRowId(0);
        eScr.lstEmail.SetRow(firstRowId, True, True);
    }
    else
    {
        rowIndex = ROW_HEADERS;
        headerIndex = HEADER_FROM;
        SetFocus(eScr.btnHeaderFrom);
        focusIndex = ROW_HEADERS;
    }
}

function MoveToHeaders()
{
    local HXComputerScreenEmail eScr;
    eScr = HXComputerScreenEmail(screen);
    if (eScr == None || eScr.btnHeaderFrom == None)
        return;
    rowIndex = ROW_HEADERS;
    focusIndex = ROW_HEADERS;
    headerIndex = HEADER_FROM;
    SetFocus(eScr.btnHeaderFrom);
}

function MoveToList()
{
    local HXComputerScreenEmail eScr;
    local int firstRowId;
    eScr = HXComputerScreenEmail(screen);
    if (eScr == None || eScr.lstEmail == None || eScr.lstEmail.GetNumRows() <= 0)
    {
        MoveToActionBar();
        return;
    }
    rowIndex = ROW_LIST;
    focusIndex = 0;
    focused = eScr.lstEmail;
    firstRowId = eScr.lstEmail.IndexToRowId(0);
    eScr.lstEmail.SetRow(firstRowId, True, True);
}

function MoveToActionBar()
{
    local HXComputerScreenEmail eScr;
    eScr = HXComputerScreenEmail(screen);
    if (eScr == None)
        return;

    class'ComputerButtonBarNav'.static.CollectButtons(
        eScr.winButtonBar, barBtns, barCount);
    actionBarIndex = class'ComputerButtonBarNav'.static.FindPrimaryIndex(
        eScr.winButtonBar, barBtns, barCount, eScr.ButtonLabelLogout);
    if (actionBarIndex < 0)
        actionBarIndex = 0;
    rowIndex = ROW_ACTIONBAR;
    focusIndex = ROW_ACTIONBAR;
    if (actionBarIndex < barCount)
        SetFocus(barBtns[actionBarIndex]);
}

function bool HandleDPad(int dx, int dy)
{
    local HXComputerScreenEmail eScr;
    local int prevRowId, newRowId;

    eScr = HXComputerScreenEmail(screen);
    if (eScr == None)
        return true;

    if (dy == 0)
    {
        if (rowIndex == ROW_HEADERS && dx != 0)
        {
            if (dx > 0 && headerIndex == HEADER_FROM)
            {
                headerIndex = HEADER_SUBJECT;
                SetFocus(eScr.btnHeaderSubject);
            }
            else if (dx < 0 && headerIndex == HEADER_SUBJECT)
            {
                headerIndex = HEADER_FROM;
                SetFocus(eScr.btnHeaderFrom);
            }
            return true;
        }
        if (rowIndex == ROW_ACTIONBAR && dx != 0)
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
        return true;
    }

    if (rowIndex == ROW_HEADERS)
    {
        if (dy > 0)
            MoveToList();
        else
            MoveToActionBar();
        return true;
    }

    if (rowIndex == ROW_LIST && eScr.lstEmail != None)
    {
        prevRowId = eScr.lstEmail.GetFocusRow();
        if (dy > 0)
            eScr.lstEmail.MoveRow(MOVELIST_Down, True, True);
        else
            eScr.lstEmail.MoveRow(MOVELIST_Up, True, True);
        newRowId = eScr.lstEmail.GetFocusRow();
        if (newRowId == prevRowId)
        {
            if (dy > 0)
                MoveToActionBar();
            else
                MoveToHeaders();
        }
        return true;
    }

    if (rowIndex == ROW_ACTIONBAR)
    {
        if (dy < 0)
            MoveToList();
        else
            MoveToHeaders();
        return true;
    }
    return true;
}

function bool HandleActivate(byte button)
{
    if (button != 200)
        return true;

    if (rowIndex == ROW_LIST)
        return true;

    if (focused != None
        && MenuUIBorderButtonWindow(focused) != None
        && focused.bIsSensitive)
    {
        MenuUIBorderButtonWindow(focused).PressButton();
    }
    return true;
}

function bool GetFocusedRect(out float x, out float y, out float w, out float h)
{
    if (rowIndex == ROW_LIST && focused != None)
        return Super(ComputerScreenNavSub).GetFocusedRect(x, y, w, h);
    return false;
}

function bool HandleScroll(float ry)
{
    local HXComputerScreenEmail eScr;
    local MenuUIScrollAreaWindow winScroll;

    eScr = HXComputerScreenEmail(screen);
    if (eScr == None || eScr.winEmail == None)
        return false;

    if (Abs(ry) < ScrollDeadzone)
    {
        scrollAccum = 0.0;
        return false;
    }

    scrollAccum += ry;
    if (Abs(scrollAccum) < ScrollThreshold)
        return true;

    winScroll = MenuUIScrollAreaWindow(eScr.winEmail.GetParent().GetParent());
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
    nav.AddHint("rs", "Scroll text");
    return false;
}
