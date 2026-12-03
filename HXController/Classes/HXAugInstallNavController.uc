//=============================================================================
// HXAugInstallNavController — MedBot aug installation screen navigation for
// HXPersonaScreenAugmentationsMedBot.
//=============================================================================
class HXAugInstallNavController extends MenuNavController;

var HXHUDMedBotAugItemButton augRow1[16];     // col 0 — left
var HXHUDMedBotAugItemButton augRow2[16];     // col 1 — right
var int                      rowCount;

var int focusRow;
var int focusCol;
var bool bListDirty;

function HXHUDMedBotAugItemButton ColButton(int row, int col)
{
    if (row < 0 || row >= rowCount)
        return None;
    if (col == 0)
        return augRow1[row];
    return augRow2[row];
}

function CollectAugButtons()
{
    local HXPersonaScreenAugmentationsMedBot s;
    local Window rowWin;
    local HXHUDMedBotAugCanWindow row;
    local int i;

    rowCount = 0;
    for (i = 0; i < ArrayCount(augRow1); i++)
    {
        augRow1[i] = None;
        augRow2[i] = None;
    }

    s = HXPersonaScreenAugmentationsMedBot(screen);
    if (s == None || s.winAugsTile == None)
        return;

    rowWin = s.winAugsTile.GetBottomChild();
    while (rowWin != None && rowCount < ArrayCount(augRow1))
    {
        row = HXHUDMedBotAugCanWindow(rowWin);
        if (row != None && row.btnAug1 != None
                && row.btnAug1.GetClientObject() != None)
        {
            augRow1[rowCount] = row.btnAug1;
            if (row.btnAug2 != None && row.btnAug2.GetClientObject() != None)
                augRow2[rowCount] = row.btnAug2;
            rowCount++;
        }
        rowWin = rowWin.GetHigherSibling();
    }

    bListDirty = false;

    class'HXControllerDebug'.static.NavLog(
        "DXC-NAV HXAugInstall collected rows=" $ string(rowCount));
}

function MarkListDirty()
{
    bListDirty = true;
    focused = None;
}

function OnScreenDescendantAdded(Window descendant)
{
    if (HXHUDMedBotAugCanWindow(descendant) != None)
        MarkListDirty();
}

function OnScreenDescendantRemoved(Window descendant)
{
    if (HXHUDMedBotAugCanWindow(descendant) != None)
        MarkListDirty();
}

function RefreshIfDirty()
{
    local HXHUDMedBotAugItemButton btn;

    if (!bListDirty)
        return;

    CollectAugButtons();

    focused = None;
    if (rowCount == 0)
    {
        focusRow = -1;
        focusCol = 0;
        return;
    }

    if (focusRow < 0)
        focusRow = 0;
    else if (focusRow >= rowCount)
        focusRow = rowCount - 1;

    btn = ColButton(focusRow, focusCol);
    if (btn == None)
    {
        focusCol = 0;
        btn = ColButton(focusRow, 0);
    }
    if (btn != None)
    {
        focused = btn;
        HXPersonaScreenAugmentationsMedBot(screen).SelectAugmentation(btn);
        class'HXControllerDebug'.static.NavLog(
            "DXC-NAV HXAugInstall focus rehome row=" $ string(focusRow)
                $ " col=" $ string(focusCol));
    }
}

function NavTick(float deltaSeconds)
{
    RefreshIfDirty();
}

function bool GetFocusedRect(out float x, out float y, out float w, out float h)
{
    local Window root;
    local float lx, ly;
    local PersonaItemButton btn;

    if (!IsFocusedLive())
        return false;

    btn = PersonaItemButton(focused);
    if (btn != None && !btn.bSelected)
    {
        root = focused.GetRootWindow();
        lx = 0;
        ly = 0;
        focused.ConvertCoordinates(focused, lx, ly, root, x, y);
        w = focused.width;
        h = focused.height;
        return true;
    }

    return Super.GetFocusedRect(x, y, w, h);
}

function InitFocus()
{
    local HXHUDMedBotAugItemButton btn;

    CollectAugButtons();

    focusRow = -1;
    focusCol = 0;
    focused  = None;

    if (rowCount == 0)
        return;

    focusRow = 0;
    focusCol = 0;
    btn      = ColButton(0, 0);
    if (btn != None)
    {
        focused = btn;
        HXPersonaScreenAugmentationsMedBot(screen).SelectAugmentation(btn);
        class'HXControllerDebug'.static.NavLog(
            "DXC-NAV HXAugInstall focus init row=0 col=0");
    }
}

function bool HandleDPad(int dx, int dy)
{
    local int newRow, newCol;
    local HXHUDMedBotAugItemButton btn;

    RefreshIfDirty();
    if (rowCount == 0)
        return true;

    if (dy != 0)
    {
        if (dy > 0)
            newRow = (focusRow + 1) % rowCount;
        else
            newRow = (focusRow - 1 + rowCount) % rowCount;
        newCol = focusCol;
        btn = ColButton(newRow, newCol);
        if (btn == None)
        {
            btn = ColButton(newRow, 0);
            if (btn != None)
                newCol = 0;
        }
    }
    else if (dx != 0)
    {
        if (dx > 0)
            newCol = 1;
        else
            newCol = 0;
        newRow = focusRow;
        if (newCol == focusCol)
            return true;
        btn = ColButton(newRow, newCol);
        if (btn == None)
            return true;
    }
    else
    {
        return true;
    }

    if (btn == None)
        return true;

    focusRow = newRow;
    focusCol = newCol;
    focused  = btn;
    HXPersonaScreenAugmentationsMedBot(screen).SelectAugmentation(btn);
    class'HXControllerDebug'.static.NavLog(
        "DXC-NAV HXAugInstall focus row=" $ string(newRow)
            $ " col=" $ string(newCol));
    return true;
}

function bool HandleActivate(byte button)
{
    local HXPersonaScreenAugmentationsMedBot s;

    RefreshIfDirty();
    s = HXPersonaScreenAugmentationsMedBot(screen);
    if (s == None)
        return true;

    if (button == 200)
    {
        if (s.InstallButton != None && s.InstallButton.bIsSensitive)
        {
            s.InstallButton.PressButton();
            class'HXControllerDebug'.static.NavLog("DXC-NAV HXAugInstall install");
        }
        return true;
    }

    return true;
}

function BuildHints()
{
    AddHint("a", "Install");
    AddHint("b", "Close");
}

defaultproperties
{
    bAllowRepeat=False
}
