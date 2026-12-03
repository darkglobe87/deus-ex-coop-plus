//=============================================================================
// HXRechargeNavController — gamepad nav for HXHUDRechargeWindow (RepairBot UI).
//=============================================================================
class HXRechargeNavController extends MenuNavController;

function InitFocus()
{
    local HXHUDRechargeWindow s;

    s = HXHUDRechargeWindow(screen);
    if (s == None)
        return;

    if (s.btnRecharge != None && s.btnRecharge.bIsSensitive)
        focused = s.btnRecharge;
    else
        focused = s.btnClose;

    if (focused != None)
        SetFocus(focused);
}

function bool HandleDPad(int dx, int dy)
{
    local HXHUDRechargeWindow s;
    local Window candidate;

    if (dx == 0)
        return true;

    s = HXHUDRechargeWindow(screen);
    if (s == None || s.btnClose == None || s.btnRecharge == None)
        return true;

    if (focused == s.btnRecharge)
        candidate = s.btnClose;
    else
        candidate = s.btnRecharge;

    if (candidate == None || !candidate.bIsSensitive)
        return true;

    SetFocus(candidate);

    if (focused == s.btnRecharge)
        class'HXControllerDebug'.static.NavLog("DXC-NAV FOCUS recharge=recharge");
    else
        class'HXControllerDebug'.static.NavLog("DXC-NAV FOCUS recharge=close");
    return true;
}

function bool HandleActivate(byte button)
{
    local HXHUDRechargeWindow s;

    s = HXHUDRechargeWindow(screen);

    if (button == 201)
    {
        if (s != None && s.btnClose != None)
            s.btnClose.PressButton();
        return true;
    }

    if (button != 200)
        return true;

    if (focused != None && ButtonWindow(focused) != None && focused.bIsSensitive)
        ButtonWindow(focused).PressButton();
    return true;
}

function bool AllowsMenuToggle()
{
    return false;
}

function BuildHints()
{
    AddHint("a", "Recharge");
    AddHint("b", "Close");
}

defaultproperties
{
    bAllowRepeat=False
}
