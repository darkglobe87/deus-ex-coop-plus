//=============================================================================
// HXKeypadNavController — gamepad nav for HXHUDKeypadWindow's 4x3 keypad.
//=============================================================================
class HXKeypadNavController extends MenuNavController;

const COLS = 3;
const ROWS = 4;

function InitFocus()
{
    local HXHUDKeypadWindow s;

    s = HXHUDKeypadWindow(screen);
    if (s == None)
        return;
    focusIndex = 0;
    focused = s.btnKeys[0];
}

function bool HandleDPad(int dx, int dy)
{
    local HXHUDKeypadWindow s;
    local int col, row;

    s = HXHUDKeypadWindow(screen);
    if (s == None)
        return true;

    col = focusIndex % COLS;
    row = focusIndex / COLS;

    if (dx != 0)
        col = (col + dx + COLS) % COLS;
    if (dy != 0)
        row = (row + dy + ROWS) % ROWS;

    focusIndex = row * COLS + col;
    focused = s.btnKeys[focusIndex];

    class'HXControllerDebug'.static.NavLog(
        "DXC-NAV FOCUS keypad=" $ string(focusIndex));
    return true;
}

function bool HandleActivate(byte button)
{
    local HXHUDKeypadWindow s;
    local Window root;

    if (button == 201)
    {
        s = HXHUDKeypadWindow(screen);
        if (s != None)
        {
            root = s.GetRootWindow();
            if (root != None)
                DeusExRootWindow(root).PopWindow();
        }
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
    AddHint("a", "Press");
    AddHint("b", "Cancel");
}

defaultproperties
{
    bAllowRepeat=False
}
