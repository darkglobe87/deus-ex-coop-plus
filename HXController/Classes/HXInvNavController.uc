//=============================================================================
// HXInvNavController — Inventory grid navigation + per-button activations for
// HXPersonaScreenInventory and HXFixPersonaScreenInventory.
//
// HX adaptations:
//   - Item buttons are HXPersonaInventoryItemButton.
//   - Grid slot helpers (SetInvSlots, IsEmptyItemSlot, PlaceItemInSlot,
//     maxInvCols, maxInvRows, MoveItemButton) live on HXPersonaScreenInventory
//     (MoveItemButton uses HXPlayerPawn.RequestInventoryTransaction).
//   - Weapon mod apply uses HXWeaponMod / HXWeapon (ApplyMod + DestroyMod).
//   - Change Ammo presses s.BtnChangeAmmo, routing through
//     HXFixPersonaScreenInventory.WeaponChangeAmmo() on co-op clients.
//=============================================================================
class HXInvNavController extends MenuNavController;

const ScrollDeadzone  = 10.0;
const ScrollThreshold = 500.0;

var float scrollAccum;

var Window modSourceButton;
var localized String NoCompatibleWeaponLabel;

var int cursorX, cursorY;
var int moveOrigX, moveOrigY;

function InitFocus()
{
    local HXPersonaScreenInventory s;
    local Window first;
    scrollAccum = 0.0;
    s = HXPersonaScreenInventory(screen);
    if (s == None)
        return;
    first = FirstItemButton(s);
    if (first != None)
    {
        focused = first;
        SeedCursor(first);
        s.SelectInventory(PersonaItemButton(first));
    }
}

function bool GetFocusedRect(out float x, out float y, out float w, out float h)
{
    local Window root;
    local float lx, ly;

    if (!IsFocusedLive())
        return false;

    if (subDialogActive == 'ModApply')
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

function SeedCursor(Window w)
{
    local HXPersonaInventoryItemButton btn;
    btn = HXPersonaInventoryItemButton(w);
    if (btn != None)
    {
        cursorX = btn.dragPosX;
        cursorY = btn.dragPosY;
    }
}

function bool GetItemRect(Window w, out int x0, out int y0, out int x1, out int y1)
{
    local HXPersonaInventoryItemButton btn;
    local Inventory inv;

    btn = HXPersonaInventoryItemButton(w);
    if (btn == None)
        return false;
    inv = Inventory(btn.GetClientObject());
    if (inv == None)
        return false;

    x0 = btn.dragPosX;
    y0 = btn.dragPosY;
    x1 = x0 + inv.invSlotsX - 1;
    y1 = y0 + inv.invSlotsY - 1;
    return true;
}

function int SpanDist(int v, int lo, int hi)
{
    if (v < lo)
        return lo - v;
    if (v > hi)
        return v - hi;
    return 0;
}

function UpdateCursorAfterMove(Window next, int dx, int dy)
{
    local int x0, y0, x1, y1;

    if (!GetItemRect(next, x0, y0, x1, y1))
        return;

    if (dx != 0)
    {
        if (dx > 0)
            cursorX = x0;
        else
            cursorX = x1;
        if (cursorY < y0)
            cursorY = y0;
        else if (cursorY > y1)
            cursorY = y1;
    }
    else if (dy != 0)
    {
        if (dy > 0)
            cursorY = y0;
        else
            cursorY = y1;
        if (cursorX < x0)
            cursorX = x0;
        else if (cursorX > x1)
            cursorX = x1;
    }
}

function OnFocusedDestroyed()
{
    local HXPersonaScreenInventory s;
    local Window nbr;

    s = HXPersonaScreenInventory(screen);
    if (s == None)
    {
        Super.OnFocusedDestroyed();
        return;
    }

    nbr = FindNearestToCursor(s);
    if (nbr == None)
    {
        Super.OnFocusedDestroyed();
        return;
    }

    focused = nbr;
    ClampCursorInto(nbr);
    s.SelectInventory(PersonaItemButton(nbr));
    class'HXControllerDebug'.static.NavLog("DXC-NAV INV-RECOVER focus=" $ string(nbr));
}

function Window FindNearestToCursor(HXPersonaScreenInventory s)
{
    local Window c, best;
    local int x0, y0, x1, y1;
    local int d, bestD;
    local HXPersonaInventoryItemButton btn, bestBtn;

    if (s == None || s.WinItems == None)
        return None;

    c = s.WinItems.GetTopChild();
    while (c != None)
    {
        if (GetItemRect(c, x0, y0, x1, y1))
        {
            d = SpanDist(cursorX, x0, x1) + SpanDist(cursorY, y0, y1);
            btn = HXPersonaInventoryItemButton(c);
            if (best == None
                || d < bestD
                || (d == bestD
                    && (btn.dragPosY < bestBtn.dragPosY
                        || (btn.dragPosY == bestBtn.dragPosY
                            && btn.dragPosX < bestBtn.dragPosX))))
            {
                best = c;
                bestD = d;
                bestBtn = btn;
            }
        }
        c = c.GetLowerSibling();
    }
    return best;
}

function ClampCursorInto(Window w)
{
    local int x0, y0, x1, y1;

    if (!GetItemRect(w, x0, y0, x1, y1))
        return;
    if (cursorX < x0)
        cursorX = x0;
    else if (cursorX > x1)
        cursorX = x1;
    if (cursorY < y0)
        cursorY = y0;
    else if (cursorY > y1)
        cursorY = y1;
}

function Window FirstItemButton(HXPersonaScreenInventory s)
{
    local Window c, best;
    local HXPersonaInventoryItemButton btn, bestBtn;

    if (s == None || s.WinItems == None)
        return None;

    c = s.WinItems.GetTopChild();
    while (c != None)
    {
        btn = HXPersonaInventoryItemButton(c);
        if (btn != None)
        {
            if (best == None
                || btn.dragPosY < bestBtn.dragPosY
                || (btn.dragPosY == bestBtn.dragPosY && btn.dragPosX < bestBtn.dragPosX))
            {
                best = c;
                bestBtn = btn;
            }
        }
        c = c.GetLowerSibling();
    }
    return best;
}

function bool HandleDPad(int dx, int dy)
{
    local HXPersonaScreenInventory s;
    local Window next;

    if (subDialogActive == 'WheelAssign')
        return true;

    if (subDialogActive == 'Move')
    {
        MoveNudge(dx, dy);
        return true;
    }

    if (subDialogActive == 'ModApply')
    {
        s = HXPersonaScreenInventory(screen);
        if (s == None || focused == None)
            return true;

        next = FindNearestInDirection(s, focused, dx, dy);
        if (next == None)
            next = FindWrapTarget(s, focused, dx, dy);

        if (next != None && next != focused)
        {
            focused = next;
            UpdateCursorAfterMove(next, dx, dy);
        }
        return true;
    }

    s = HXPersonaScreenInventory(screen);
    if (s == None || focused == None)
        return true;

    next = FindNearestInDirection(s, focused, dx, dy);
    if (next == None)
        next = FindWrapTarget(s, focused, dx, dy);

    if (next != None && next != focused)
    {
        focused = next;
        UpdateCursorAfterMove(next, dx, dy);
        s.SelectInventory(PersonaItemButton(next));
        class'HXControllerDebug'.static.NavLog("DXC-NAV FOCUS item=" $ string(next));
    }
    return true;
}

function Window FindNearestInDirection(HXPersonaScreenInventory s, Window from, int dx, int dy)
{
    local Window c, best;
    local int fx0, fy0, fx1, fy1;
    local int jx0, jy0, jx1, jy1;
    local int laneDist, dirDist, bestLane, bestDir;
    local bool bInDir;

    if (s == None || s.WinItems == None || !GetItemRect(from, fx0, fy0, fx1, fy1))
        return None;

    c = s.WinItems.GetTopChild();
    while (c != None)
    {
        if (c != from && GetItemRect(c, jx0, jy0, jx1, jy1))
        {
            bInDir = false;
            if (dx > 0 && jx0 > fx1)
            {
                bInDir = true;
                dirDist = jx0 - fx1;
                laneDist = SpanDist(cursorY, jy0, jy1);
            }
            else if (dx < 0 && jx1 < fx0)
            {
                bInDir = true;
                dirDist = fx0 - jx1;
                laneDist = SpanDist(cursorY, jy0, jy1);
            }
            else if (dy > 0 && jy0 > fy1)
            {
                bInDir = true;
                dirDist = jy0 - fy1;
                laneDist = SpanDist(cursorX, jx0, jx1);
            }
            else if (dy < 0 && jy1 < fy0)
            {
                bInDir = true;
                dirDist = fy0 - jy1;
                laneDist = SpanDist(cursorX, jx0, jx1);
            }

            if (bInDir
                && (best == None
                    || laneDist < bestLane
                    || (laneDist == bestLane && dirDist < bestDir)))
            {
                best = c;
                bestLane = laneDist;
                bestDir = dirDist;
            }
        }
        c = c.GetLowerSibling();
    }
    return best;
}

function Window FindWrapTarget(HXPersonaScreenInventory s, Window from, int dx, int dy)
{
    local Window c, best;
    local int fx0, fy0, fx1, fy1;
    local int jx0, jy0, jx1, jy1;
    local int laneDist, dirKey, bestLane, bestDir;

    if (s == None || s.WinItems == None || !GetItemRect(from, fx0, fy0, fx1, fy1))
        return None;

    c = s.WinItems.GetTopChild();
    while (c != None)
    {
        if (c != from && GetItemRect(c, jx0, jy0, jx1, jy1))
        {
            if (dx != 0)
            {
                laneDist = SpanDist(cursorY, jy0, jy1);
                if (dx < 0)
                    dirKey = -jx1;
                else
                    dirKey = jx0;
            }
            else
            {
                laneDist = SpanDist(cursorX, jx0, jx1);
                if (dy < 0)
                    dirKey = -jy1;
                else
                    dirKey = jy0;
            }

            if (best == None
                || laneDist < bestLane
                || (laneDist == bestLane && dirKey < bestDir))
            {
                best = c;
                bestLane = laneDist;
                bestDir = dirKey;
            }
        }
        c = c.GetLowerSibling();
    }
    return best;
}

function bool HandleActivate(byte button)
{
    local HXPersonaScreenInventory s;
    local Inventory inv;
    local DeusExPickup pk;
    local bool bUseItem;

    if (subDialogActive == 'WheelAssign')
    {
        ResolveAssignWheel(button);
        return true;
    }

    if (subDialogActive == 'ModApply')
    {
        ResolveModApply(button);
        return true;
    }

    if (subDialogActive == 'Move')
    {
        ResolveMove(button);
        return true;
    }

    s = HXPersonaScreenInventory(screen);
    if (s == None)
        return true;

    if (button == 200)        // IK_Joy1 (A)
    {
        if (s.SelectedItem != None && HXWeaponMod(s.SelectedItem.GetClientObject()) != None)
        {
            EnterModApply(s);
            return true;
        }

        inv = None;
        if (s.SelectedItem != None)
            inv = Inventory(s.SelectedItem.GetClientObject());
        pk = DeusExPickup(inv);
        bUseItem = (pk != None && pk.bActivatable && pk.bCanHaveMultipleCopies)
                   || (ChargedPickup(inv) != None);

        if (bUseItem && s.BtnUse != None && s.BtnUse.bIsSensitive)
            s.BtnUse.PressButton();
        else if (s.BtnEquip != None && s.BtnEquip.bIsSensitive)
            s.BtnEquip.PressButton();
        else if (s.BtnUse != None && s.BtnUse.bIsSensitive)
            s.BtnUse.PressButton();
        return true;
    }

    if (button == 202)        // IK_Joy3 (X): belt-assign wheel.
    {
        OpenAssignWheel(s);
        return true;
    }

    if (button == 203)        // IK_Joy4 (Y): enter move-item mode.
    {
        EnterMove(s);
        return true;
    }

    if (button == 208)        // IK_Joy9 (L-stick click): change ammo.
    {
        if (s.BtnChangeAmmo != None && s.BtnChangeAmmo.bIsSensitive)
            s.BtnChangeAmmo.PressButton();
        return true;
    }

    if (button == 209)        // IK_Joy10 (R-stick click): drop.
    {
        if (s.BtnDrop != None && s.BtnDrop.bIsSensitive)
            s.BtnDrop.PressButton();
        return true;
    }

    return true;
}

function bool HandleScroll(float ry)
{
    local HXPersonaScreenInventory s;

    s = HXPersonaScreenInventory(screen);
    if (s == None || s.WinInfo == None || s.WinInfo.winScroll == None)
        return false;

    if (Abs(ry) < ScrollDeadzone)
    {
        scrollAccum = 0.0;
        return false;
    }

    scrollAccum += ry;

    if (Abs(scrollAccum) < ScrollThreshold)
        return true;

    if (s.WinInfo.winScroll.vScale == None)
    {
        scrollAccum = 0.0;
        return false;
    }

    if (scrollAccum > 0.0)
        s.WinInfo.winScroll.vScale.MoveThumb(MOVETHUMB_StepUp);
    else
        s.WinInfo.winScroll.vScale.MoveThumb(MOVETHUMB_StepDown);

    scrollAccum = 0.0;
    return true;
}

function OpenAssignWheel(HXPersonaScreenInventory s)
{
    local HXControllerRootWindow root;
    local Inventory inv;

    if (s == None || s.SelectedItem == None)
        return;

    inv = Inventory(s.SelectedItem.GetClientObject());
    if (inv == None)
        return;

    if (inv.IsA('NanoKeyRing') || inv.IsA('HXNanoKeyRing'))
        return;

    root = HXControllerRootWindow(s.GetRootWindow());
    if (root == None || root.radial == None)
        return;

    root.radial.Open(root.radial.WM_BeltAssign, inv, true, s);
    subDialogActive = 'WheelAssign';
    class'HXControllerDebug'.static.NavLog("DXC-WHEEL OPEN mode=BeltAssign source=" $ inv.ItemName);
}

function ResolveAssignWheel(byte button)
{
    local HXControllerRootWindow root;

    root = HXControllerRootWindow(screen.GetRootWindow());
    if (root == None || root.radial == None)
    {
        subDialogActive = '';
        return;
    }

    if (button == 200)
    {
        if (root.radial.highlightedSlot >= 0)
            root.radial.Close(true);
        else
            root.radial.Close(false);
    }
    else if (button == 201)
    {
        root.radial.Close(false);
    }
    else
    {
        return;
    }

    subDialogActive = '';
}

function bool IsEligibleWeapon(Window tile, HXWeaponMod mod)
{
    local HXWeapon wpn;

    if (tile == None || mod == None)
        return false;

    wpn = HXWeapon(tile.GetClientObject());
    if (wpn == None)
        return false;

    return mod.CanUpgradeWeapon(wpn);
}

function Window FirstEligibleWeapon(HXPersonaScreenInventory s, HXWeaponMod mod, out int count)
{
    local Window c, best;
    local HXPersonaInventoryItemButton btn, bestBtn;

    count = 0;
    if (s == None || s.WinItems == None || mod == None)
        return None;

    c = s.WinItems.GetTopChild();
    while (c != None)
    {
        btn = HXPersonaInventoryItemButton(c);
        if (btn != None && IsEligibleWeapon(btn, mod))
        {
            count++;
            if (best == None
                || btn.dragPosY < bestBtn.dragPosY
                || (btn.dragPosY == bestBtn.dragPosY && btn.dragPosX < bestBtn.dragPosX))
            {
                best = c;
                bestBtn = btn;
            }
        }
        c = c.GetLowerSibling();
    }
    return best;
}

function EnterModApply(HXPersonaScreenInventory s)
{
    local HXWeaponMod mod;
    local Window first;
    local int count;

    if (s == None || s.SelectedItem == None)
        return;

    mod = HXWeaponMod(s.SelectedItem.GetClientObject());
    if (mod == None)
        return;

    first = FirstEligibleWeapon(s, mod, count);
    if (count == 0 || first == None)
    {
        if (s.winStatus != None)
            s.winStatus.AddText(NoCompatibleWeaponLabel);
        class'HXControllerDebug'.static.NavLog("DXC-NAV MODAPPLY no-target mod=" $ mod.ItemName);
        return;
    }

    modSourceButton = focused;
    focused = first;
    SeedCursor(first);
    subDialogActive = 'ModApply';
    class'HXControllerDebug'.static.NavLog(
        "DXC-NAV MODAPPLY ENTER mod=" $ mod.ItemName $ " targets=" $ string(count));
}

function ApplyModToFocusedWeapon(HXPersonaScreenInventory s)
{
    local HXWeaponMod mod;
    local HXWeapon wpn;

    if (s == None || s.SelectedItem == None || focused == None)
        return;

    mod = HXWeaponMod(s.SelectedItem.GetClientObject());
    wpn = HXWeapon(focused.GetClientObject());
    if (mod == None || wpn == None || !mod.CanUpgradeWeapon(wpn))
        return;

    mod.ApplyMod(wpn);
    s.player.RemoveObjectFromBelt(mod);
    if (s.winStatus != None)
        s.winStatus.AddText(Sprintf(s.WeaponUpgradedLabel, wpn.itemName));
    mod.DestroyMod();

    class'HXControllerDebug'.static.NavLog("DXC-NAV MODAPPLY APPLY weapon=" $ wpn.ItemName);

    s.SelectInventory(PersonaItemButton(focused));
}

function ResolveModApply(byte button)
{
    local HXPersonaScreenInventory s;

    s = HXPersonaScreenInventory(screen);
    if (s == None)
    {
        subDialogActive = '';
        modSourceButton = None;
        return;
    }

    if (button == 200)
    {
        if (s.SelectedItem != None && focused != None
            && IsEligibleWeapon(focused, HXWeaponMod(s.SelectedItem.GetClientObject())))
        {
            ApplyModToFocusedWeapon(s);
            subDialogActive = '';
            modSourceButton = None;
        }
    }
    else if (button == 201)
    {
        if (modSourceButton != None)
        {
            focused = modSourceButton;
            SeedCursor(modSourceButton);
        }
        modSourceButton = None;
        subDialogActive = '';
        class'HXControllerDebug'.static.NavLog("DXC-NAV MODAPPLY CANCEL");
    }
}

function EnterMove(HXPersonaScreenInventory s)
{
    local Inventory inv;

    if (s == None || s.SelectedItem == None || focused == None)
        return;

    inv = Inventory(s.SelectedItem.GetClientObject());
    if (inv == None)
        return;

    moveOrigX = inv.invPosX;
    moveOrigY = inv.invPosY;

    s.bDragging = True;
    s.ClearSpecialHighlights();
    s.SelectInventory(None);
    s.SetInvSlots(inv, 0);

    focused.Raise();
    HXPersonaInventoryItemButton(focused).SetDropFill(True);

    subDialogActive = 'Move';
    class'HXControllerDebug'.static.NavLog("DXC-NAV MOVE ENTER item=" $ inv.ItemName);
}

function MoveNudge(int dx, int dy)
{
    local HXPersonaScreenInventory s;
    local HXPersonaInventoryItemButton btn;
    local Inventory inv;
    local int nx, ny, maxX, maxY;

    s = HXPersonaScreenInventory(screen);
    btn = HXPersonaInventoryItemButton(focused);
    if (s == None || btn == None)
        return;
    inv = Inventory(btn.GetClientObject());
    if (inv == None)
        return;

    nx = btn.dragPosX + dx;
    ny = btn.dragPosY + dy;

    maxX = s.maxInvCols - inv.invSlotsX;
    maxY = s.maxInvRows - inv.invSlotsY;
    if (nx < 0)
        nx = 0;
    else if (nx > maxX)
        nx = maxX;
    if (ny < 0)
        ny = 0;
    else if (ny > maxY)
        ny = maxY;

    s.SetItemButtonPos(btn, nx, ny);
    btn.SetDropFill(s.IsEmptyItemSlot(inv, nx, ny));
}

function ResolveMove(byte button)
{
    local HXPersonaScreenInventory s;
    local HXPersonaInventoryItemButton btn;
    local Inventory inv;

    s = HXPersonaScreenInventory(screen);
    btn = HXPersonaInventoryItemButton(focused);
    if (s == None || btn == None)
    {
        EndMove();
        return;
    }
    inv = Inventory(btn.GetClientObject());
    if (inv == None)
    {
        EndMove();
        return;
    }

    if (button == 200)        // A: place if valid.
    {
        if (s.IsEmptyItemSlot(inv, btn.dragPosX, btn.dragPosY))
        {
            s.MoveItemButton(btn, btn.dragPosX, btn.dragPosY);
            EndMove();
            s.SelectInventory(btn);
            class'HXControllerDebug'.static.NavLog(
                "DXC-NAV MOVE PLACE x=" $ string(btn.dragPosX) $ " y=" $ string(btn.dragPosY));
        }
    }
    else if (button == 201)   // B: cancel, restore original position.
    {
        s.PlaceItemInSlot(inv, moveOrigX, moveOrigY);
        s.SetItemButtonPos(btn, moveOrigX, moveOrigY);
        EndMove();
        s.SelectInventory(btn);
        class'HXControllerDebug'.static.NavLog("DXC-NAV MOVE CANCEL");
    }
}

function EndMove()
{
    local HXPersonaScreenInventory s;

    s = HXPersonaScreenInventory(screen);
    if (s != None)
        s.bDragging = False;
    subDialogActive = '';
}

function Detach()
{
    local HXPersonaScreenInventory s;
    local Inventory inv;

    if (subDialogActive == 'Move')
    {
        s = HXPersonaScreenInventory(screen);
        if (s != None && focused != None)
        {
            inv = Inventory(focused.GetClientObject());
            if (inv != None)
                s.PlaceItemInSlot(inv, moveOrigX, moveOrigY);
            s.bDragging = False;
        }
        subDialogActive = '';
    }
    Super.Detach();
}

function BuildHints()
{
    local HXPersonaScreenInventory s;
    local Inventory inv;
    local DeusExPickup pk;
    local string aLabel;

    if (subDialogActive == 'ModApply')
    {
        AddHint("a", "Apply mod");
        AddHint("b", "Cancel");
        return;
    }
    if (subDialogActive == 'Move')
    {
        AddHint("a", "Place");
        AddHint("b", "Cancel");
        return;
    }
    if (subDialogActive == 'WheelAssign')
    {
        AddHint("a", "Assign");
        AddHint("b", "Cancel");
        return;
    }

    s = HXPersonaScreenInventory(screen);
    aLabel = "";
    if (s != None && s.SelectedItem != None)
    {
        inv = Inventory(s.SelectedItem.GetClientObject());
        pk = DeusExPickup(inv);

        if (HXWeaponMod(inv) != None)
            aLabel = "Apply mod";
        else if (((pk != None && pk.bActivatable && pk.bCanHaveMultipleCopies)
                  || ChargedPickup(inv) != None)
                 && s.BtnUse != None && s.BtnUse.bIsSensitive)
            aLabel = "Use";
        else if (s.BtnEquip != None && s.BtnEquip.bIsSensitive)
        {
            if (inv == s.player.inHand || inv == s.player.inHandPending)
                aLabel = "Unequip";
            else
                aLabel = "Equip";
        }
        else if (s.BtnUse != None && s.BtnUse.bIsSensitive)
            aLabel = "Use";
    }
    if (aLabel != "")
        AddHint("a", aLabel);

    AddHint("x", "Assign slot");
    AddHint("y", "Move");
    if (s != None && s.BtnChangeAmmo != None && s.BtnChangeAmmo.bIsSensitive)
        AddHint("ls", "Change ammo");
    AddHint("rs", "Drop/Scroll info");
    AddHint("lb", "Prev tab");
    AddHint("rb", "Next tab");
    AddHint("b", "Close");
}

defaultproperties
{
    bAllowRepeat=False
    NoCompatibleWeaponLabel="No compatible weapon to upgrade"
}
