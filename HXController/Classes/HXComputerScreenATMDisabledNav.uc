//=============================================================================
// HXComputerScreenATMDisabledNav — sub-controller for HXComputerScreenATMDisabled.
//=============================================================================
class HXComputerScreenATMDisabledNav extends ComputerScreenNavSub;

var MenuUIActionButtonWindow barBtns[5];
var int barCount;

function OnEnter(HXComputerUIWindow s)
{
    local HXComputerScreenATMDisabled dScr;

    Super.OnEnter(s);

    dScr = HXComputerScreenATMDisabled(s);
    if (dScr == None || dScr.winButtonBar == None)
        return;

    class'ComputerButtonBarNav'.static.CollectButtons(
        dScr.winButtonBar, barBtns, barCount);

    if (barCount > 0)
    {
        focusIndex = 0;
        SetFocus(barBtns[0]);
    }
}

function bool HandleDPad(int dx, int dy)
{
    return true;
}

function bool HandleActivate(byte button)
{
    if (button != 200)
        return true;
    if (focused != None
        && MenuUIActionButtonWindow(focused) != None
        && focused.bIsSensitive)
    {
        MenuUIActionButtonWindow(focused).PressButton();
    }
    return true;
}
