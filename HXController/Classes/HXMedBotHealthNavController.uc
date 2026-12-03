//=============================================================================
// HXMedBotHealthNavController — gamepad nav for HXPersonaScreenHealthMedBot.
//=============================================================================
class HXMedBotHealthNavController extends MenuNavController;

function InitFocus()
{
    local HXPersonaScreenHealthMedBot s;

    s = HXPersonaScreenHealthMedBot(screen);
    if (s == None || s.btnHealAll == None)
        return;
    SetFocus(s.btnHealAll);
}

function bool HandleDPad(int dx, int dy)
{
    return true;
}

function bool HandleActivate(byte button)
{
    if (button != 200)
        return true;

    if (focused != None && ButtonWindow(focused) != None && focused.bIsSensitive)
        ButtonWindow(focused).PressButton();
    return true;
}

function BuildHints()
{
    AddHint("a", "Heal");
    AddHint("b", "Close");
}

defaultproperties
{
    bAllowRepeat=False
}
