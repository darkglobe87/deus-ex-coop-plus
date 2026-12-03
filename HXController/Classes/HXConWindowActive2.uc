//=============================================================================
// HXConWindowActive2 — HXConWindowActive subclass installed via launcher's
// SubTitleFix native hook.
//
// Adds:
//   1. Widescreen 16:9+ cinematic letterbox/subtitle fix (Kentie/MKE).
//   2. Gamepad cursor-mode gating so ShowCursor() doesn't flash the OS cursor.
//   3. Key bubbling for unrecognised keys (IK_Joy1..16 / IK_JoyPov*) so
//      HXControllerRootWindow receives conversation gamepad navigation.
//=============================================================================
class HXConWindowActive2 extends HXConWindowActive;

function bool IsPadCursor()
{
    local HXControllerRootWindow cr;
    cr = HXControllerRootWindow(GetRootWindow());
    return cr != None && cr.IsGamepadCursorMode();
}

event InitWindow()
{
    Super.InitWindow();
    if (IsPadCursor())
        root.ShowCursor(False);
}

event DestroyWindow()
{
    if (!IsPadCursor())
        root.ShowCursor(True);
}

function AddButton(ConChoiceWindow newButton)
{
    if (!IsPadCursor())
        root.ShowCursor(True);
    conChoices[numChoices++] = newButton;
}

function bool ButtonActivated(Window buttonPressed)
{
    local int buttonIndex;

    if (bRestrictInput)
        return True;
    bRestrictInput = True;

    if (moveMode != MM_None)
        return True;

    for (buttonIndex = 0; buttonIndex < numChoices; buttonIndex++)
    {
        if (conChoices[buttonIndex] == buttonPressed)
        {
            if (!IsPadCursor())
                root.ShowCursor(False);
            HXPlayerPawn(player).ServerPlayConPlayChoice(buttonIndex);
            Clear();
            break;
        }
    }
    return True;
}

function CalculateWindowSizes()
{
    local float lowerHeight, upperHeight, lowerCurrentPos, upperCurrentPos;
    local float recWidth, recHeight, cinHeight, minLowerHeight;
    local RootWindow r;

    r = GetRootWindow();

    if (bForcePlay)
    {
        minLowerHeight  = int(height * lowerFinalHeightPercent);
        cinHeight       = Min(r.height - minLowerHeight, r.width * 0.5625);
        upperCurrentPos = 0;
        upperHeight     = int(0.5 * (r.height - cinHeight));
        lowerCurrentPos = upperHeight + cinHeight;
        lowerHeight     = upperHeight;
        if (upperHeight < 0)
            r.ResetRenderViewport();
        else
            r.SetRenderViewport(0, upperHeight, width, cinHeight);
    }
    else
    {
        upperHeight = int(height * upperFinalHeightPercent);
        lowerHeight = int(height * lowerFinalHeightPercent);
        lowerCurrentPos = int(height - (lowerHeight * currentWindowPos));
        upperCurrentPos = int(-upperHeight * (1.0 - currentWindowPos));
        if (r != None)
            r.SetRenderViewport(0, upperCurrentPos + upperHeight,
                                width, lowerCurrentPos - (upperCurrentPos + upperHeight));
    }

    if (upperConWindow != None)
        upperConWindow.ConfigureChild(0, upperCurrentPos, width, upperHeight);
    if (lowerConWindow != None)
        lowerConWindow.ConfigureChild(0, lowerCurrentPos, width, lowerHeight);

    if (winReceived != None)
    {
        winReceived.QueryPreferredSize(recWidth, recHeight);
        winReceived.ConfigureChild(10, lowerCurrentPos - recHeight - 5, recWidth, recHeight);
    }
}

event bool VirtualKeyPressed(EInputKey key, bool bRepeat)
{
    local bool bHandled;
    local byte bkey;

    bkey = key;
    // Always let gamepad keys bubble up to HXControllerRootWindow.
    if ((bkey >= 200 && bkey <= 215) || (bkey >= 240 && bkey <= 243))
        return False;

    if (bRestrictInput)
        return True;

    if (bForcePlay)
    {
        if (key == IK_Escape)
        {
            AbortCinematicConvo();
            return True;
        }
        return False;
    }

    if (IsKeyDown(IK_Ctrl) && key == IK_F9)
    {
        player.ConsoleCommand("SHOT");
        return True;
    }

    bHandled = True;
    switch (key)
    {
        case IK_Escape:
        case IK_Enter:
        case IK_Space:
            if (numChoices == 0)
                HXPlayerPawn(player).ServerPlayNextConPlayEvent();
            break;

        case IK_Up:
        case IK_Down:
            bHandled = False;
            break;

        default:
            bHandled = False;
            break;
    }
    return bHandled;
}
