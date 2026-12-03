//=============================================================================
// HXComputerScreenLoginNav — sub-controller for HXComputerScreenLogin.
//=============================================================================
class HXComputerScreenLoginNav extends ComputerScreenNavSub;

const ROW_USERNAME  = 0;
const ROW_PASSWORD  = 1;
const ROW_ACTIONBAR = 2;
const NUM_ROWS      = 3;

var int rowIndex;
var int actionBarIndex;
var MenuUIActionButtonWindow barBtns[5];
var int barCount;

function OnEnter(HXComputerUIWindow s)
{
    local HXComputerScreenLogin loginScr;

    Super.OnEnter(s);

    loginScr = HXComputerScreenLogin(s);
    if (loginScr == None)
        return;
    if (loginScr.editUserName == None || loginScr.winButtonBar == None)
        return;

    class'ComputerButtonBarNav'.static.CollectButtons(
        loginScr.winButtonBar, barBtns, barCount);

    rowIndex = ROW_USERNAME;
    actionBarIndex = class'ComputerButtonBarNav'.static.FindPrimaryIndex(
        loginScr.winButtonBar, barBtns, barCount, loginScr.ButtonLabelLogin);
    if (actionBarIndex < 0)
        actionBarIndex = 0;

    focusIndex = 0;
    SetFocus(loginScr.editUserName);

    class'HXControllerDebug'.static.NavLog(
        "DXC-TERM LOGIN-INIT row=" $ string(rowIndex)
        $ " barCount=" $ string(barCount));
}

function Window GetRowWindow(int row)
{
    local HXComputerScreenLogin loginScr;

    loginScr = HXComputerScreenLogin(screen);
    if (loginScr == None)
        return None;

    if (row == ROW_USERNAME)
        return loginScr.editUserName;
    if (row == ROW_PASSWORD)
        return loginScr.editPassword;
    if (row == ROW_ACTIONBAR && actionBarIndex >= 0 && actionBarIndex < barCount)
        return barBtns[actionBarIndex];
    return None;
}

function MoveToRow(int newRow)
{
    local HXComputerScreenLogin loginScr;
    local Window w;

    loginScr = HXComputerScreenLogin(screen);
    if (loginScr == None)
        return;

    if (newRow == ROW_ACTIONBAR)
    {
        class'ComputerButtonBarNav'.static.CollectButtons(
            loginScr.winButtonBar, barBtns, barCount);
        actionBarIndex = class'ComputerButtonBarNav'.static.FindPrimaryIndex(
            loginScr.winButtonBar, barBtns, barCount, loginScr.ButtonLabelLogin);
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

    if (rowIndex == ROW_USERNAME)
    {
        OpenKeyboardFor(HXComputerScreenLogin(screen).editUserName, "ENTER USERNAME");
        return true;
    }
    if (rowIndex == ROW_PASSWORD)
    {
        OpenKeyboardFor(HXComputerScreenLogin(screen).editPassword, "ENTER PASSWORD");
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
    local HXComputerScreenLogin loginScr;

    loginScr = HXComputerScreenLogin(screen);
    if (loginScr == None || focused == None)
        return;

    if (rowIndex == ROW_ACTIONBAR
        && loginScr.editUserName != None
        && loginScr.editUserName.IsFocusWindow())
    {
        rowIndex = ROW_USERNAME;
        focusIndex = ROW_USERNAME;
        SetFocus(loginScr.editUserName);
        class'HXControllerDebug'.static.NavLog(
            "DXC-TERM LOGIN-RESYNC row=USERNAME (vanilla reset detected)");
    }
}
