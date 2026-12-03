//=============================================================================
// HXAugsNavController — augmentation slot grid + Upgrade activation for
// HXPersonaScreenAugmentations.
//=============================================================================
class HXAugsNavController extends MenuNavController;

const ScrollDeadzone  = 10.0;
const ScrollThreshold = 500.0;

var float scrollAccum;

function InitFocus()
{
    local HXPersonaScreenAugmentations s;
    local PersonaAugmentationItemButton btn;
    local int i;

    scrollAccum = 0.0;
    s = HXPersonaScreenAugmentations(screen);
    if (s == None)
        return;

    for (i = 0; i < arrayCount(s.augItems); i++)
    {
        btn = s.augItems[i];
        if (btn != None)
        {
            focused = btn;
            s.SelectAugmentation(btn);
            return;
        }
    }
}

function bool HandleDPad(int dx, int dy)
{
    local HXPersonaScreenAugmentations s;
    local Window root;
    local PersonaAugmentationItemButton btn, bestBtn;
    local float fx, fy, cx, cy, bx, by;
    local float distance, bestDist;
    local bool bSkip;
    local int i;

    s = HXPersonaScreenAugmentations(screen);
    if (s == None || focused == None)
        return true;

    root = focused.GetRootWindow();

    focused.ConvertCoordinates(focused, 0, 0, root, fx, fy);
    fx = fx + focused.width  * 0.5;
    fy = fy + focused.height * 0.5;

    bestDist = 100000000.0;
    bestBtn = None;

    for (i = 0; i < arrayCount(s.augItems); i++)
    {
        btn = s.augItems[i];
        bSkip = false;
        if (btn != None && btn != PersonaAugmentationItemButton(focused))
        {
            btn.ConvertCoordinates(btn, 0, 0, root, bx, by);
            cx = bx + btn.width  * 0.5;
            cy = by + btn.height * 0.5;

            if (dx > 0 && cx <= fx) bSkip = true;
            if (!bSkip && dx < 0 && cx >= fx) bSkip = true;
            if (!bSkip && dy > 0 && cy <= fy) bSkip = true;
            if (!bSkip && dy < 0 && cy >= fy) bSkip = true;

            if (!bSkip)
            {
                distance = (cx - fx) * (cx - fx) + (cy - fy) * (cy - fy);
                if (distance < bestDist)
                {
                    bestDist = distance;
                    bestBtn = btn;
                }
            }
        }
    }

    if (bestBtn != None)
    {
        focused = bestBtn;
        s.SelectAugmentation(bestBtn);
        class'HXControllerDebug'.static.NavLog("DXC-NAV FOCUS aug=" $ string(bestBtn));
    }
    return true;
}

function bool HandleActivate(byte button)
{
    local HXPersonaScreenAugmentations s;

    s = HXPersonaScreenAugmentations(screen);
    if (s == None)
        return true;

    if (button == 200)   // A: toggle focused aug
    {
        if (s.btnActivate != None && s.btnActivate.bIsSensitive)
            s.btnActivate.PressButton();
        return true;
    }

    if (button == 202)   // X: upgrade
    {
        if (s.btnUpgrade != None && s.btnUpgrade.bIsSensitive)
            s.btnUpgrade.PressButton();
        return true;
    }

    if (button == 203)   // Y: use bioelectric cell
    {
        if (s.btnUseCell != None && s.btnUseCell.bIsSensitive)
            s.btnUseCell.PressButton();
        return true;
    }

    return true;
}

function bool HandleScroll(float ry)
{
    local HXPersonaScreenAugmentations s;

    s = HXPersonaScreenAugmentations(screen);
    if (s == None || s.winInfo == None || s.winInfo.winScroll == None)
        return false;

    if (Abs(ry) < ScrollDeadzone)
    {
        scrollAccum = 0.0;
        return false;
    }

    scrollAccum += ry;

    if (Abs(scrollAccum) < ScrollThreshold)
        return true;

    if (s.winInfo.winScroll.vScale == None)
    {
        scrollAccum = 0.0;
        return false;
    }

    if (scrollAccum > 0.0)
        s.winInfo.winScroll.vScale.MoveThumb(MOVETHUMB_StepUp);
    else
        s.winInfo.winScroll.vScale.MoveThumb(MOVETHUMB_StepDown);

    scrollAccum = 0.0;
    return true;
}

function BuildHints()
{
    AddHint("a", "Toggle");
    AddHint("x", "Upgrade");
    AddHint("y", "Use Cell");
    AddHint("rs", "Scroll info");
    AddHint("lb", "Prev tab");
    AddHint("rb", "Next tab");
    AddHint("b", "Close");
}

defaultproperties
{
    bAllowRepeat=False
}
