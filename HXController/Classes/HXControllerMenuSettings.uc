//=============================================================================
// HXControllerMenuSettings — HXMenuSettings subclass adding a "Controller"
// button cleanly without modifying HX.u.
//
// Swapped in client-side by HXControllerRootWindow.InvokeMenuScreen().
//=============================================================================
class HXControllerMenuSettings extends HXMenuSettings;

function CreateMenuButtons()
{
    local int i, lastIdx;

    // Find the last populated button (typically "Previous Menu").
    lastIdx = -1;
    for (i = 0; i < ArrayCount(ButtonDefaults); i++)
    {
        if (ButtonNames[i] != "")
            lastIdx = i;
        else
            break;
    }

    // Insert "Controller" right above the last button if there is a spare slot.
    if (lastIdx >= 0 && lastIdx + 1 < ArrayCount(ButtonDefaults))
    {
        ButtonNames[lastIdx + 1] = ButtonNames[lastIdx];
        ButtonDefaults[lastIdx + 1] = ButtonDefaults[lastIdx];
        ButtonDefaults[lastIdx + 1].Y = ButtonDefaults[lastIdx].Y + 36;

        ButtonNames[lastIdx] = "Controller";
        ButtonDefaults[lastIdx].Action = MA_MenuScreen;
        ButtonDefaults[lastIdx].Invoke = Class'MenuScreenController';
        ButtonDefaults[lastIdx].Key = "";

        ClientHeight += 36;
        if (ClientWindow != None)
            ClientWindow.SetSize(ClientWidth, ClientHeight);
    }

    Super.CreateMenuButtons();
}
