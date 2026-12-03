//=============================================================================
// HXComputerScreenATMWithdrawNav — sub-controller for HXComputerScreenATMWithdraw.
//=============================================================================
class HXComputerScreenATMWithdrawNav extends ComputerScreenNavSub;

const ROW_WITHDRAW  = 0;
const ROW_ACTIONBAR = 1;
const NUM_ROWS      = 2;

var int rowIndex;
var int actionBarIndex;
var MenuUIActionButtonWindow barBtns[5];
var int barCount;

function OnEnter(HXComputerUIWindow s)
{
    local HXComputerScreenATMWithdraw wScr;

    Super.OnEnter(s);

    wScr = HXComputerScreenATMWithdraw(s);
    if (wScr == None)
        return;
    if (wScr.editWithdraw == None || wScr.winButtonBar == None)
        return;

    class'ComputerButtonBarNav'.static.CollectButtons(
        wScr.winButtonBar, barBtns, barCount);

    rowIndex = ROW_WITHDRAW;
    actionBarIndex = class'ComputerButtonBarNav'.static.FindPrimaryIndex(
        wScr.winButtonBar, barBtns, barCount, wScr.ButtonLabelWithdraw);
    if (actionBarIndex < 0)
        actionBarIndex = 0;

    focusIndex = 0;
    SetFocus(wScr.editWithdraw);

    class'HXControllerDebug'.static.NavLog(
        "DXC-TERM ATM-WITHDRAW-INIT row=" $ string(rowIndex)
        $ " barCount=" $ string(barCount));
}

function Window GetRowWindow(int row)
{
    local HXComputerScreenATMWithdraw wScr;

    wScr = HXComputerScreenATMWithdraw(screen);
    if (wScr == None)
        return None;

    if (row == ROW_WITHDRAW)
        return wScr.editWithdraw;
    if (row == ROW_ACTIONBAR && actionBarIndex >= 0 && actionBarIndex < barCount)
        return barBtns[actionBarIndex];
    return None;
}

function MoveToRow(int newRow)
{
    local HXComputerScreenATMWithdraw wScr;
    local Window w;

    wScr = HXComputerScreenATMWithdraw(screen);
    if (wScr == None)
        return;

    if (newRow == ROW_ACTIONBAR)
    {
        class'ComputerButtonBarNav'.static.CollectButtons(
            wScr.winButtonBar, barBtns, barCount);
        actionBarIndex = class'ComputerButtonBarNav'.static.FindPrimaryIndex(
            wScr.winButtonBar, barBtns, barCount, wScr.ButtonLabelWithdraw);
        if (actionBarIndex < 0)
            actionBarIndex = 0;
    }

    rowIndex = newRow;
    focusIndex = newRow;
    w = GetRowWindow(newRow);
    SetFocus(w);

    class'HXControllerDebug'.static.NavLog(
        "DXC-TERM SUB-DPAD screen=" $ string(screen.Class)
        $ " row=" $ string(newRow) $ " barIdx=" $ string(actionBarIndex));
}

function bool HandleDPad(int dx, int dy)
{
    local int newIdx;

    if (dy != 0)
    {
        newIdx = (rowIndex + dy + NUM_ROWS) % NUM_ROWS;
        MoveToRow(newIdx);
        return true;
    }

    if (dx != 0 && rowIndex == ROW_ACTIONBAR)
    {
        if (dx < 0)
            actionBarIndex = class'ComputerButtonBarNav'.static.MoveLeft(
                barBtns, barCount, actionBarIndex);
        else
            actionBarIndex = class'ComputerButtonBarNav'.static.MoveRight(
                barBtns, barCount, actionBarIndex);
        SetFocus(barBtns[actionBarIndex]);
        class'HXControllerDebug'.static.NavLog(
            "DXC-TERM SUB-DPAD screen=" $ string(screen.Class)
            $ " row=" $ string(rowIndex) $ " barIdx=" $ string(actionBarIndex));
        return true;
    }

    return true;
}

function bool HandleActivate(byte button)
{
    if (button != 200)
        return true;

    if (rowIndex == ROW_WITHDRAW)
    {
        OpenKeyboardFor(HXComputerScreenATMWithdraw(screen).editWithdraw,
                        "WITHDRAW AMOUNT");
        return true;
    }

    if (rowIndex == ROW_ACTIONBAR
        && focused != None
        && MenuUIActionButtonWindow(focused) != None
        && focused.bIsSensitive)
    {
        class'HXControllerDebug'.static.NavLog(
            "DXC-TERM SUB-ACTIVATE press=" $ MenuUIActionButtonWindow(focused).buttonText);
        MenuUIActionButtonWindow(focused).PressButton();
    }
    return true;
}
