//=============================================================================
// HXComputerScreenATMLoginNav — sub-controller for HXComputerScreenATM.
//=============================================================================
class HXComputerScreenATMLoginNav extends ComputerScreenNavSub;

const ROW_ACCOUNT   = 0;
const ROW_PIN       = 1;
const ROW_ACTIONBAR = 2;
const NUM_ROWS      = 3;

var int rowIndex;
var int actionBarIndex;
var MenuUIActionButtonWindow barBtns[5];
var int barCount;

function OnEnter(HXComputerUIWindow s)
{
    local HXComputerScreenATM atmScr;

    Super.OnEnter(s);

    atmScr = HXComputerScreenATM(s);
    if (atmScr == None)
        return;
    if (atmScr.editAccount == None || atmScr.winButtonBar == None)
        return;

    class'ComputerButtonBarNav'.static.CollectButtons(
        atmScr.winButtonBar, barBtns, barCount);

    rowIndex = ROW_ACCOUNT;
    actionBarIndex = class'ComputerButtonBarNav'.static.FindPrimaryIndex(
        atmScr.winButtonBar, barBtns, barCount, atmScr.ButtonLabelLogin);
    if (actionBarIndex < 0)
        actionBarIndex = 0;

    focusIndex = 0;
    SetFocus(atmScr.editAccount);

    class'HXControllerDebug'.static.NavLog(
        "DXC-TERM ATM-LOGIN-INIT row=" $ string(rowIndex)
        $ " barCount=" $ string(barCount));
}

function Window GetRowWindow(int row)
{
    local HXComputerScreenATM atmScr;

    atmScr = HXComputerScreenATM(screen);
    if (atmScr == None)
        return None;

    if (row == ROW_ACCOUNT)
        return atmScr.editAccount;
    if (row == ROW_PIN)
        return atmScr.editPIN;
    if (row == ROW_ACTIONBAR && actionBarIndex >= 0 && actionBarIndex < barCount)
        return barBtns[actionBarIndex];
    return None;
}

function MoveToRow(int newRow)
{
    local HXComputerScreenATM atmScr;
    local Window w;

    atmScr = HXComputerScreenATM(screen);
    if (atmScr == None)
        return;

    if (newRow == ROW_ACTIONBAR)
    {
        class'ComputerButtonBarNav'.static.CollectButtons(
            atmScr.winButtonBar, barBtns, barCount);
        actionBarIndex = class'ComputerButtonBarNav'.static.FindPrimaryIndex(
            atmScr.winButtonBar, barBtns, barCount, atmScr.ButtonLabelLogin);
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

    if (rowIndex == ROW_ACCOUNT)
    {
        OpenKeyboardFor(HXComputerScreenATM(screen).editAccount, "ENTER ACCOUNT");
        return true;
    }
    if (rowIndex == ROW_PIN)
    {
        OpenKeyboardFor(HXComputerScreenATM(screen).editPIN, "ENTER PIN");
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

function OnTick(float deltaSeconds)
{
    local HXComputerScreenATM atmScr;

    atmScr = HXComputerScreenATM(screen);
    if (atmScr == None || focused == None)
        return;

    if (rowIndex == ROW_ACTIONBAR
        && atmScr.editAccount != None
        && atmScr.editAccount.IsFocusWindow())
    {
        rowIndex = ROW_ACCOUNT;
        focusIndex = ROW_ACCOUNT;
        SetFocus(atmScr.editAccount);
        class'HXControllerDebug'.static.NavLog(
            "DXC-TERM ATM-LOGIN-RESYNC row=ACCOUNT (vanilla reset detected)");
    }
}
