//=============================================================================
// HXSkillsNavController — vertical list of PersonaSkillButtonWindow rows for
// HXPersonaScreenSkills.
//=============================================================================
class HXSkillsNavController extends MenuNavController;

function InitFocus()
{
    local HXPersonaScreenSkills s;
    s = HXPersonaScreenSkills(screen);
    if (s == None)
        return;

    focusIndex = FindFirstNonNullSkill(s);
    if (focusIndex >= 0)
    {
        focused = s.skillButtons[focusIndex];
        s.SelectSkillButton(s.skillButtons[focusIndex]);
    }
}

function int FindFirstNonNullSkill(HXPersonaScreenSkills s)
{
    local int i;
    for (i = 0; i < ArrayCount(s.skillButtons); i++)
    {
        if (s.skillButtons[i] != None)
            return i;
    }
    return -1;
}

function bool HandleDPad(int dx, int dy)
{
    local HXPersonaScreenSkills s;
    local int step, i, n, idx;

    s = HXPersonaScreenSkills(screen);
    if (s == None || dy == 0)
        return true;

    if (dy > 0)
        step = 1;
    else
        step = -1;

    n = ArrayCount(s.skillButtons);
    idx = focusIndex;
    for (i = 0; i < n; i++)
    {
        idx = (idx + step + n) % n;
        if (s.skillButtons[idx] != None)
        {
            focusIndex = idx;
            focused = s.skillButtons[idx];
            s.SelectSkillButton(s.skillButtons[idx]);
            class'HXControllerDebug'.static.NavLog("DXC-NAV FOCUS skill=" $ string(idx));
            return true;
        }
    }
    return true;
}

function bool HandleActivate(byte button)
{
    local HXPersonaScreenSkills s;
    if (button != 200)
        return true;
    s = HXPersonaScreenSkills(screen);
    if (s == None || focused == None)
        return true;
    if (s.btnUpgrade != None && s.btnUpgrade.bIsSensitive)
        s.btnUpgrade.PressButton();
    return true;
}

function BuildHints()
{
    AddHint("a", "Upgrade");
    AddHint("lb", "Prev tab");
    AddHint("rb", "Next tab");
    AddHint("b", "Close");
}
