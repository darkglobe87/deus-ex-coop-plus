//=============================================================================
// RadialMenuWindow — HX co-op gamepad weapon / augmentation / belt-assign wheel.
//
// HX adaptations vs single-player DXController:
//   - Reads HXDeusExHUD(root.hud).HXBelt (root.hud.belt is None in HX).
//   - Toggles augmentations via HXPlayerPawn(player).ToggleAugmentation(slot)
//     so activation replicates to the server and works with HXFixAugsMutator.
//   - Assigns belt slots via HXPlayerPawn(player).AddObjectToBelt().
//=============================================================================
class RadialMenuWindow extends HUDBaseWindow;

const WM_None       = 0;
const WM_Weapon     = 1;
const WM_Aug        = 2;
const WM_BeltAssign = 3;

const StickDeadzone     = 10.0;
const DegreesPerRadian  = 57.2957795;
const ViewLockGrace     = 0.3;
const FocusGrace        = 0.4;

const WheelRadius      = 130.0;
const IconSize         = 48.0;
const NumberRadius     = 90.0;
const PlateDiameter    = 360.0;
const PlateTexSize     = 1024.0;
const WedgeTexSize     = 1024.0;

var Texture wedgeTex[10];

var bool  bOpen;
var bool  bSticky;
var Inventory sourceItem;
var Window    stickySourceScreen;
var int   mode;
var float stickX, stickY;
var int   highlightedSlot;
var Augmentation augSlots[10];
var Color colAugActive;
var Color colAugInactive;
var float HighlightIntensity;

var float viewLockUntil;
var int   lastFocusedSlot;
var float lastFocusTime;
var bool  bLogOrderOnDraw;

function HXHUDObjectBelt GetHXBelt()
{
    local HXRootWindow root;
    local HXDeusExHUD hxHud;

    root = HXRootWindow(GetRootWindow());
    if (root == None)
        return None;
    hxHud = HXDeusExHUD(root.hud);
    if (hxHud == None)
        return None;
    return hxHud.HXBelt;
}

function Open(int newMode, optional Inventory item, optional bool bStickyMode, optional Window sourceScreen)
{
    if (bOpen)
        return;
    bOpen = true;
    mode = newMode;
    stickX = 0.0;
    stickY = 0.0;
    highlightedSlot = -1;
    lastFocusedSlot = -1;
    lastFocusTime = 0.0;
    bSticky = bStickyMode;
    sourceItem = item;
    stickySourceScreen = sourceScreen;

    Raise();
    bLogOrderOnDraw = true;

    if (mode == WM_Aug)
        PopulateAugSlots();
    class'HXControllerDebug'.static.NavLog("DXC-WHEEL OPEN mode=" $ string(newMode));
}

function PopulateAugSlots()
{
    local Augmentation aug;
    local int i, idx;

    for (i = 0; i < 10; i++)
        augSlots[i] = None;

    if (player == None || player.AugmentationSystem == None)
        return;

    aug = player.AugmentationSystem.FirstAug;
    while (aug != None)
    {
        if (aug.bHasIt && !aug.bAlwaysActive)
        {
            idx = aug.HotKeyNum - 3;
            if (idx >= 0 && idx < 10)
                augSlots[idx] = aug;
        }
        aug = aug.next;
    }
}

function Close(bool bApply)
{
    local HXRootWindow root;
    local HXHUDObjectBelt belt;
    local HXPlayerPawn hxp;
    local Inventory inv;
    local Augmentation aug;
    local string actionLog;

    if (!bOpen)
        return;

    actionLog = "cancel";

    if (bApply)
    {
        root = HXRootWindow(GetRootWindow());
        if (root != None && root.GetTopWindow() != None)
        {
            if (bSticky && root.GetTopWindow() == stickySourceScreen)
            {
                // Expected in sticky belt-assign mode.
            }
            else
            {
                bApply = false;
                actionLog = "cancel-ui";
            }
        }
    }

    if (!bSticky && bApply && highlightedSlot < 0 && lastFocusedSlot >= 0 && player != None
        && (player.Level.TimeSeconds - lastFocusTime) < FocusGrace)
    {
        highlightedSlot = lastFocusedSlot;
    }

    hxp = HXPlayerPawn(player);

    if (bApply && highlightedSlot >= 0 && hxp != None)
    {
        if (mode == WM_Weapon)
        {
            belt = GetHXBelt();
            if (belt != None)
            {
                inv = belt.objects[highlightedSlot].GetItem();
                if (inv != None)
                {
                    hxp.ActivateBelt(highlightedSlot);
                    actionLog = "equip";
                }
                else
                {
                    hxp.PutInHand(None);
                    actionLog = "unequip";
                }
            }
        }
        else if (mode == WM_Aug)
        {
            aug = augSlots[highlightedSlot];
            if (aug != None)
            {
                // Replicated HX server RPC (handles Muscle aug fix too).
                hxp.ToggleAugmentation(highlightedSlot);
                actionLog = "toggle-aug:" $ string(highlightedSlot);
            }
        }
        else if (mode == WM_BeltAssign)
        {
            if (sourceItem != None && highlightedSlot != 0)
            {
                hxp.AddObjectToBelt(sourceItem, highlightedSlot, false);
                actionLog = "assign:" $ string(highlightedSlot);
            }
        }
    }

    class'HXControllerDebug'.static.NavLog("DXC-WHEEL CLOSE slot=" $ string(highlightedSlot)
        $ " action=" $ actionLog);

    bOpen = false;
    highlightedSlot = -1;
    if (player != None)
        viewLockUntil = player.Level.TimeSeconds + ViewLockGrace;
}

function bool IsViewLocked()
{
    if (bOpen)
        return true;
    if (player != None && player.Level.TimeSeconds < viewLockUntil)
        return true;
    return false;
}

function float ComputeAngleDegrees(float x, float y)
{
    local float angle;
    if (Abs(y) < 0.001)
    {
        if (x >= 0) return 90.0;
        return 270.0;
    }
    angle = Atan(x / y) * DegreesPerRadian;
    if (y < 0)
        angle += 180.0;
    else if (angle < 0)
        angle += 360.0;
    return angle;
}

function UpdateStick(float x, float y)
{
    local float mag, angle;
    local int   slot, oldSlot;

    stickX = x;
    stickY = y;

    if (!bOpen)
        return;

    oldSlot = highlightedSlot;

    mag = Sqrt(x * x + y * y);
    if (mag < StickDeadzone)
    {
        highlightedSlot = -1;
    }
    else
    {
        angle = ComputeAngleDegrees(x, y);
        slot = int((angle + 18.0) / 36.0) % 10;
        highlightedSlot = slot;
    }

    if (highlightedSlot >= 0)
    {
        lastFocusedSlot = highlightedSlot;
    }
    else if (oldSlot >= 0 && player != None)
    {
        lastFocusTime = player.Level.TimeSeconds;
    }

    if (highlightedSlot != oldSlot)
        class'HXControllerDebug'.static.NavLog("DXC-WHEEL HL slot=" $ string(highlightedSlot));
}

function OnTopWindowPushed(Window pushed)
{
    if (!bOpen)
        return;
    if (bSticky && pushed == stickySourceScreen)
        return;
    Close(false);
}

function OnPreTravel()
{
    local int i;

    Close(false);
    for (i = 0; i < 10; i++)
        augSlots[i] = None;
    sourceItem = None;
    stickySourceScreen = None;
}

event DrawWindow(GC gc)
{
    local int i;
    local float cx, cy;
    local Color tintWhite, tintAug;
    local HXHUDObjectBelt belt;
    local Inventory inv;
    local Augmentation aug;

    Super.DrawWindow(gc);

    if (!bOpen)
        return;

    cx = width  * 0.5;
    cy = height * 0.5;

    DrawBackplate(gc, cx, cy);

    tintWhite = ColorAlpha(255, 255, 255, 255);

    if (highlightedSlot >= 0)
        DrawHighlightSlice(gc, cx, cy, highlightedSlot);

    if (mode == WM_Weapon || mode == WM_BeltAssign)
    {
        belt = GetHXBelt();
        if (belt == None)
            return;
        for (i = 0; i < 10; i++)
        {
            inv = belt.objects[i].GetItem();
            DrawSlot(gc, i, cx, cy, inv);
            DrawSlotNumber(gc, cx, cy, i, string(i));
        }
    }
    else if (mode == WM_Aug)
    {
        for (i = 0; i < 10; i++)
        {
            aug = augSlots[i];
            if (aug != None && aug.IsActive())
                tintAug = colAugActive;
            else
                tintAug = colAugInactive;
            DrawAugSlot(gc, i, cx, cy, aug, tintAug);
            DrawSlotNumber(gc, cx, cy, i, string(i + 3));
        }
    }

    DrawCentreReadout(gc, cx, cy, tintWhite);
}

function DrawBackplate(GC gc, float cx, float cy)
{
    if (bSticky && backgroundDrawStyle == DSTY_Translucent)
    {
        gc.SetStyle(DSTY_Modulated);
        gc.DrawStretchedTexture(cx - PlateDiameter * 0.5, cy - PlateDiameter * 0.5,
                                PlateDiameter, PlateDiameter,
                                0, 0, PlateTexSize, PlateTexSize,
                                Texture'HXController.WheelVeil');
    }

    gc.SetStyle(backgroundDrawStyle);
    gc.SetTileColor(colBackground);
    gc.DrawStretchedTexture(cx - PlateDiameter * 0.5, cy - PlateDiameter * 0.5,
                            PlateDiameter, PlateDiameter,
                            0, 0, PlateTexSize, PlateTexSize,
                            Texture'HXController.WheelPlate');
}

function DrawSlot(GC gc, int slotIdx, float cx, float cy, Inventory inv)
{
    local float angleDeg, angleRad, sx, sy, srcW, srcH;
    local Texture tex;

    angleDeg = slotIdx * 36.0;
    angleRad = angleDeg / DegreesPerRadian;
    sx = cx + WheelRadius * Sin(angleRad);
    sy = cy - WheelRadius * Cos(angleRad);

    if (inv != None)
    {
        if (inv.largeIcon != None && inv.largeIconWidth > 0 && inv.largeIconHeight > 0)
        {
            tex  = inv.largeIcon;
            srcW = inv.largeIconWidth;
            srcH = inv.largeIconHeight;
        }
        else if (inv.Icon != None)
        {
            tex  = inv.Icon;
            srcW = 40;
            srcH = 35;
        }

        if (tex != None)
            DrawIconCentered(gc, sx, sy, tex, srcW, srcH, ColorAlpha(255, 255, 255, 255));
        else
            DrawEmptyMark(gc, sx, sy);
    }
    else
    {
        DrawEmptyMark(gc, sx, sy);
    }
}

function DrawAugSlot(GC gc, int slotIdx, float cx, float cy, Augmentation aug, Color tintAug)
{
    local float angleDeg, angleRad, sx, sy, srcW, srcH;
    local Texture tex;

    angleDeg = slotIdx * 36.0;
    angleRad = angleDeg / DegreesPerRadian;
    sx = cx + WheelRadius * Sin(angleRad);
    sy = cy - WheelRadius * Cos(angleRad);

    if (aug != None)
    {
        if (aug.Icon != None)
        {
            tex  = aug.Icon;
            srcW = 52;
            srcH = 52;
        }
        else if (aug.smallIcon != None)
        {
            tex  = aug.smallIcon;
            srcW = 32;
            srcH = 32;
        }

        if (tex != None)
            DrawIconCentered(gc, sx, sy, tex, srcW, srcH, tintAug);
    }
    else
    {
        DrawEmptyMark(gc, sx, sy);
    }
}

function DrawHighlightSlice(GC gc, float cx, float cy, int slotIdx)
{
    local Texture tex;
    local Color tinted;

    if (slotIdx < 0 || slotIdx > 9)
        return;
    tex = wedgeTex[slotIdx];
    if (tex == None)
        return;

    tinted = class'DXCUITheme'.static.ScaleColor(colBorder, HighlightIntensity);

    gc.SetStyle(DSTY_Translucent);
    gc.SetTileColor(tinted);
    gc.DrawStretchedTexture(cx - PlateDiameter * 0.5, cy - PlateDiameter * 0.5,
                            PlateDiameter, PlateDiameter,
                            0, 0, WedgeTexSize, WedgeTexSize,
                            tex);
}

function DrawIconCentered(GC gc, float sx, float sy, Texture tex,
                          float srcW, float srcH, Color tileColor)
{
    local float scale, drawW, drawH;

    if (tex == None || srcW <= 0.0 || srcH <= 0.0)
        return;

    scale = IconSize / FMax(srcW, srcH);
    drawW = srcW * scale;
    drawH = srcH * scale;

    gc.SetStyle(DSTY_Masked);
    gc.SetTileColor(tileColor);
    gc.DrawStretchedTexture(sx - drawW * 0.5, sy - drawH * 0.5,
                            drawW, drawH,
                            0, 0, srcW, srcH,
                            tex);
}

function DrawSlotNumber(GC gc, float cx, float cy, int slotIdx, string label)
{
    local float angleDeg, angleRad, sx, sy, boxW, boxH;
    local Color dim;

    angleDeg = slotIdx * 36.0;
    angleRad = angleDeg / DegreesPerRadian;
    sx = cx + NumberRadius * Sin(angleRad);
    sy = cy - NumberRadius * Cos(angleRad);

    dim  = ColorAlpha(140, 150, 165, 255);
    boxW = 24;
    boxH = 14;

    gc.SetStyle(DSTY_Masked);
    gc.SetTextColor(dim);
    gc.SetFont(Font'DeusExUI.FontMenuSmall');
    gc.SetAlignments(HALIGN_Center, VALIGN_Center);
    gc.DrawText(sx - boxW * 0.5, sy - boxH * 0.5, boxW, boxH, label);
}

function DrawEmptyMark(GC gc, float sx, float sy)
{
    local Color dim;
    local float boxSize, bx, by, armLen, armThick;

    dim     = ColorAlpha(74, 81, 96, 255);
    boxSize = IconSize;
    bx      = sx - boxSize * 0.5;
    by      = sy - boxSize * 0.5;

    gc.SetStyle(DSTY_Masked);
    gc.SetTileColor(dim);
    gc.DrawBox(bx, by, boxSize, boxSize, 0, 0, 1, Texture'Solid');

    armLen   = 14.0;
    armThick = 2.0;
    gc.DrawPattern(sx - armLen * 0.5, sy - armThick * 0.5,
                   armLen, armThick, 0, 0, Texture'Solid');
    gc.DrawPattern(sx - armThick * 0.5, sy - armLen * 0.5,
                   armThick, armLen, 0, 0, Texture'Solid');
}

function DrawCentreReadout(GC gc, float cx, float cy, Color tintText)
{
    local HXHUDObjectBelt belt;
    local Inventory inv;
    local DeusExWeapon dxWeapon;
    local Augmentation aug;
    local string nameLine, statusLine;
    local float panelW, panelH, panelX, panelY;

    if (highlightedSlot < 0)
        return;

    nameLine = "";
    statusLine = "";

    if (mode == WM_Weapon)
    {
        belt = GetHXBelt();
        if (belt == None)
            return;
        inv = belt.objects[highlightedSlot].GetItem();
        if (inv == None)
        {
            nameLine   = "(empty)";
            statusLine = "";
        }
        else
        {
            nameLine = inv.ItemName;
            dxWeapon = DeusExWeapon(inv);
            if (dxWeapon != None && dxWeapon.AmmoType != None)
                statusLine = string(dxWeapon.AmmoType.AmmoAmount)
                           $ " / " $ string(dxWeapon.AmmoType.MaxAmmo);
        }
    }
    else if (mode == WM_Aug)
    {
        aug = augSlots[highlightedSlot];
        if (aug == None)
        {
            nameLine = "(unassigned)";
        }
        else
        {
            nameLine = aug.AugmentationName;
            if (aug.IsActive())
                statusLine = string(Int(aug.EnergyRate)) $ "/min  ACTIVE";
            else
                statusLine = string(Int(aug.EnergyRate)) $ "/min  OFF";
        }
    }
    else if (mode == WM_BeltAssign)
    {
        if (sourceItem != None)
        {
            if (highlightedSlot == 0)
            {
                nameLine   = "Slot 0 (KeyRing)";
                statusLine = "Reserved";
            }
            else
            {
                nameLine = sourceItem.ItemName $ " -> slot " $ string(highlightedSlot);
                belt = GetHXBelt();
                if (belt != None)
                {
                    inv = belt.objects[highlightedSlot].GetItem();
                    if (inv == None)
                        statusLine = "(empty)";
                    else
                        statusLine = "currently: " $ inv.ItemName;
                }
            }
        }
    }

    panelW = 180;
    panelH = 40;
    panelX = cx - panelW * 0.5;
    panelY = cy - panelH * 0.5;

    gc.SetStyle(DSTY_Masked);
    gc.SetTextColor(tintText);
    gc.SetFont(Font'DeusExUI.FontMenuSmall');
    gc.SetAlignments(HALIGN_Center, VALIGN_Top);
    gc.DrawText(panelX, panelY + 4, panelW, 16, nameLine);
    gc.DrawText(panelX, panelY + 20, panelW, 16, statusLine);
}

function Color ColorAlpha(int r, int g, int b, int a)
{
    local Color c;
    c.R = r;
    c.G = g;
    c.B = b;
    c.A = a;
    return c;
}

defaultproperties
{
    bOpen=False
    mode=0
    highlightedSlot=-1
    colAugActive=(R=255,G=255,B=0,A=255)
    colAugInactive=(R=100,G=100,B=100,A=255)
    HighlightIntensity=0.5
    wedgeTex(0)=Texture'HXController.Wedge0'
    wedgeTex(1)=Texture'HXController.Wedge1'
    wedgeTex(2)=Texture'HXController.Wedge2'
    wedgeTex(3)=Texture'HXController.Wedge3'
    wedgeTex(4)=Texture'HXController.Wedge4'
    wedgeTex(5)=Texture'HXController.Wedge5'
    wedgeTex(6)=Texture'HXController.Wedge6'
    wedgeTex(7)=Texture'HXController.Wedge7'
    wedgeTex(8)=Texture'HXController.Wedge8'
    wedgeTex(9)=Texture'HXController.Wedge9'
}
