//=============================================================================
// HXComputerScreenSpecialOptionsNav — sub-controller for
// HXComputerScreenSpecialOptions.
//=============================================================================
class HXComputerScreenSpecialOptionsNav extends ComputerScreenNavSub;

var int rowIndex;
var int numChoices;
var int actionBarIndex;
var MenuUIActionButtonWindow barBtns[5];
var int barCount;

var MenuUIChoiceButton choices[4];

function int CountChoices(HXComputerScreenSpecialOptions sScr)
{
    local int i, n;
    n = 0;
    for (i = 0; i < ArrayCount(sScr.optionButtons); i++)
    {
        if (sScr.optionButtons[i].btnSpecial != None)
        {
            choices[n] = sScr.optionButtons[i].btnSpecial;
            n++;
        }
    }
    return n;
}

function int FirstSensitiveChoice()
{
    local int i;
    for (i = 0; i < numChoices; i++)
    {
        if (choices[i] != None && choices[i].bIsSensitive)
            return i;
    }
    return -1;
}

function int NextSensitiveChoice(int from)
{
    local int i;
    for (i = from + 1; i < numChoices; i++)
    {
        if (choices[i] != None && choices[i].bIsSensitive)
            return i;
    }
    for (i = 0; i < from; i++)
    {
        if (choices[i] != None && choices[i].bIsSensitive)
            return i;
    }
    return -1;
}

function OnEnter(HXComputerUIWindow s)
{
    local HXComputerScreenSpecialOptions sScr;
    local int firstSensitive;

    Super.OnEnter(s);

    sScr = HXComputerScreenSpecialOptions(s);
    if (sScr == None || sScr.winButtonBar == None)
        return;

    numChoices = CountChoices(sScr);
    class'ComputerButtonBarNav'.static.CollectButtons(
        sScr.winButtonBar, barBtns, barCount);

    firstSensitive = FirstSensitiveChoice();
    if (firstSensitive >= 0)
    {
        rowIndex = firstSensitive;
        focusIndex = firstSensitive;
        SetFocus(choices[firstSensitive]);
    }
    else
    {
        MoveToActionBar();
    }
}

function MoveToActionBar()
{
    local HXComputerScreenSpecialOptions sScr;

    sScr = HXComputerScreenSpecialOptions(screen);
    if (sScr == None)
        return;

    class'ComputerButtonBarNav'.static.CollectButtons(
        sScr.winButtonBar, barBtns, barCount);

    if (sScr.btnReturn != None)
    {
        actionBarIndex = class'ComputerButtonBarNav'.static.IndexOf(
            barBtns, barCount, sScr.btnReturn);
    }
    else
    {
        actionBarIndex = class'ComputerButtonBarNav'.static.FindPrimaryIndex(
            sScr.winButtonBar, barBtns, barCount, sScr.ButtonLabelLogout);
    }
    if (actionBarIndex < 0)
        actionBarIndex = 0;

    rowIndex = numChoices;
    focusIndex = rowIndex;
    if (actionBarIndex < barCount)
        SetFocus(barBtns[actionBarIndex]);
}

function MoveToChoice(int idx)
{
    if (idx < 0 || idx >= numChoices)
        return;
    rowIndex = idx;
    focusIndex = idx;
    SetFocus(choices[idx]);
}

function bool HandleDPad(int dx, int dy)
{
    local int totalRows, newIdx, steps;

    totalRows = numChoices + 1;

    if (dy != 0)
    {
        newIdx = rowIndex;
        for (steps = 0; steps < totalRows; steps++)
        {
            newIdx = (newIdx + dy + totalRows) % totalRows;
            if (newIdx == numChoices)
                break;
            if (choices[newIdx] != None && choices[newIdx].bIsSensitive)
                break;
        }
        if (newIdx == numChoices)
            MoveToActionBar();
        else
            MoveToChoice(newIdx);
        return true;
    }

    if (dx != 0 && rowIndex == numChoices)
    {
        if (dx < 0)
            actionBarIndex = class'ComputerButtonBarNav'.static.MoveLeft(
                barBtns, barCount, actionBarIndex);
        else
            actionBarIndex = class'ComputerButtonBarNav'.static.MoveRight(
                barBtns, barCount, actionBarIndex);
        if (actionBarIndex < barCount)
            SetFocus(barBtns[actionBarIndex]);
    }
    return true;
}

function bool HandleActivate(byte button)
{
    local int next;

    if (button != 200)
        return true;

    if (focused == None || !focused.bIsSensitive)
    {
        class'HXControllerDebug'.static.NavLog(
            "DXC-TERM SPECIAL-ACTIVATE row=" $ string(rowIndex) $ " live=False");
        return true;
    }
    class'HXControllerDebug'.static.NavLog(
        "DXC-TERM SPECIAL-ACTIVATE row=" $ string(rowIndex) $ " live=True");

    if (MenuUIBorderButtonWindow(focused) != None)
        MenuUIBorderButtonWindow(focused).PressButton();

    if (rowIndex < numChoices && focused != None && !focused.bIsSensitive)
    {
        next = NextSensitiveChoice(rowIndex);
        if (next >= 0)
            MoveToChoice(next);
        else
            MoveToActionBar();
    }
    return true;
}

function bool GetFocusedRect(out float x, out float y, out float w, out float h)
{
    return false;
}
