//=============================================================================
// HXControllerConsole — HXConsole subclass for optional client-side gamepad
// support in deus-ex-coop (HX + HXFix).
//
// Preserves all HXConsole chat/message/typing behavior while adding gamepad
// gameplay controls (triggers, crouch, weapon/aug wheels, analog walk/run,
// stick scroll forwarding) and high-res console font scaling.
//
// Zero modifications to DeusEx.u or HX.u: all transient controller state lives
// here instead of on DeusExPlayer.
//=============================================================================
class HXControllerConsole extends HXConsole;

const GamepadTriggerThreshold     = 0.3;
const GamepadWalkRunThreshold     = 0.60;
const GamepadWalkRunThresholdHyst = 0.05;

var bool  bLeftTriggerHeld;
var bool  bRightTriggerHeld;
var bool  bLBHeld;
var bool  bRBHeld;
var bool  bPadWalkLatched;
var float GamepadStickX, GamepadStickY, GamepadStickMag;

// Console commands for convenience & bindings.
exec function TogglePlayerMenuWindow()
{
    local DeusExPlayer p;
    local HXControllerRootWindow root;

    if (Viewport == None)
        return;
    p = DeusExPlayer(Viewport.Actor);
    if (p == None)
        return;
    root = HXControllerRootWindow(p.rootWindow);
    if (root != None)
        root.TogglePlayerMenuWindow();
}

exec function ControllerSettings()
{
    local DeusExPlayer p;
    local HXControllerRootWindow root;

    if (Viewport == None)
        return;
    p = DeusExPlayer(Viewport.Actor);
    if (p == None)
        return;
    root = HXControllerRootWindow(p.rootWindow);
    if (root != None)
        root.InvokeMenuScreen(Class'MenuScreenController');
}

function bool IsGamepadKey(EInputKey Key)
{
    local int k;
    k = Key;
    if (k >= 0xC8 && k <= 0xD7) return true;  // IK_Joy1..IK_Joy16
    if (k >= 0xF0 && k <= 0xF3) return true;  // D-pad slots
    if (k >= 0xE0 && k <= 0xE3) return true;  // JoyX/Y/Z/R
    if (k == 0xE8 || k == 0xE9) return true;  // JoyU/JoyV
    return false;
}

// Keep console/chat readable under high-res GUI scaling.
event PostRender(Canvas C)
{
    local Font savedMed;

    if (C != None && C.LargeFont != None)
    {
        savedMed = C.MedFont;
        C.MedFont = C.LargeFont;
        Super.PostRender(C);
        C.MedFont = savedMed;
    }
    else
    {
        Super.PostRender(C);
    }
}

function HandleLeftTrigger(DeusExPlayer p, float value)
{
    local bool nowHeld;
    local DeusExWeapon w;
    local DeusExRootWindow root;

    nowHeld = (value > GamepadTriggerThreshold * 1000.0);
    if (nowHeld == bLeftTriggerHeld)
        return;
    bLeftTriggerHeld = nowHeld;

    w = DeusExWeapon(p.inHand);
    if (w == None)
        return;

    root = DeusExRootWindow(p.rootWindow);
    if (root != None && root.GetTopWindow() != None)
        return;

    if (w.bHasScope)
    {
        if (w.IsInState('Reload'))
        {
            w.bWasZoomed = nowHeld;
        }
        else if (nowHeld && !w.bZoomed)
        {
            p.ToggleScope();
        }
        else if (!nowHeld && w.bZoomed)
        {
            p.ToggleScope();
        }
    }
    else if (nowHeld && w.bHasLaser)
    {
        p.ToggleLaser();
    }
}

function HandleRightTrigger(DeusExPlayer p, float value)
{
    local bool nowHeld;

    nowHeld = (value > GamepadTriggerThreshold * 1000.0);
    if (nowHeld == bRightTriggerHeld)
        return;
    bRightTriggerHeld = nowHeld;

    if (nowHeld)
    {
        p.bFire = 1;
        p.Fire(0.0);
    }
    else
    {
        p.bFire = 0;
    }
}

function HandleLeftStick(DeusExPlayer p, float rawX, float rawY)
{
    local float mag;

    GamepadStickX = rawX;
    GamepadStickY = rawY;
    mag = Sqrt(rawX * rawX + rawY * rawY) / 1000.0;
    GamepadStickMag = FClamp(mag, 0.0, 1.0);

    // Optional walk/run hysteresis via bRun when bAlwaysRun is active.
    if (GamepadStickMag > 0.0)
    {
        if (bPadWalkLatched)
        {
            if (GamepadStickMag > GamepadWalkRunThreshold + GamepadWalkRunThresholdHyst)
                bPadWalkLatched = false;
        }
        else
        {
            if (GamepadStickMag < GamepadWalkRunThreshold - GamepadWalkRunThresholdHyst)
                bPadWalkLatched = true;
        }
        if (bPadWalkLatched)
            p.bRun = 1;
        else
            p.bRun = 0;
    }
    else if (bPadWalkLatched)
    {
        bPadWalkLatched = false;
        p.bRun = 0;
    }
}

function HandleCrouch(DeusExPlayer p, bool bPressed)
{
    if (p.bToggleCrouch)
    {
        if (bPressed)
        {
            if (p.bDuck != 0)
                p.bDuck = 0;
            else
                p.bDuck = 1;
        }
    }
    else
    {
        if (bPressed)
            p.bDuck = 1;
        else
            p.bDuck = 0;
    }
}

event bool KeyEvent(EInputKey Key, EInputAction Action, FLOAT Delta)
{
    local DeusExPlayer p;
    local HXControllerRootWindow root;

    if (Viewport != None)
        p = DeusExPlayer(Viewport.Actor);
    if (p == None)
        return Super.KeyEvent(Key, Action, Delta);

    root = HXControllerRootWindow(p.rootWindow);

    // Physical-keyboard Escape closes the on-screen keyboard cleanly before
    // HXComputerUIWindow or any screen beneath can swallow it.
    if (Key == IK_Escape && Action == IST_Press && root != None && root.CloseGamepadKeyboard())
        return true;

    if (root != None && IsGamepadKey(Key))
        root.NoticeGamepadActivity();

    if (Action == IST_Axis)
    {
        if (Abs(Delta) > 100.0
            && (Key == IK_JoyX || Key == IK_JoyY || Key == IK_JoyU || Key == IK_JoyV))
        {
            if (root != None && root.radial != None
                && (root.radial.bOpen || root.radial.bSticky || root.activeNav != None))
            {
                class'HXControllerDebug'.static.DebugLog(
                    "DXC-AXIS Key=" $ string(Key) $ " Delta=" $ string(int(Delta))
                    $ " bOpen=" $ string(root.radial.bOpen)
                    $ " bSticky=" $ string(root.radial.bSticky)
                    $ " nav=" $ string(root.activeNav != None));
            }
        }

        if (Key == IK_JoyZ)
        {
            if (root != None && root.activeNav != None
                && root.activeNav.HandleTrigger(0, Delta))
                return true;
            if (root != None && root.IsAnyUIForeground())
                HandleLeftTrigger(p, 0.0);
            else
                HandleLeftTrigger(p, Delta);
            return false;
        }
        if (Key == IK_JoyR)
        {
            if (root != None && root.activeNav != None
                && root.activeNav.HandleTrigger(1, Delta))
                return true;
            if (root != None && root.IsAnyUIForeground())
                HandleRightTrigger(p, 0.0);
            else
                HandleRightTrigger(p, Delta);
            return false;
        }
        if (Key == IK_JoyX || Key == IK_JoyY)
        {
            if (root != None && root.radial != None && root.radial.bOpen && root.radial.bSticky)
            {
                if (Key == IK_JoyX)
                    root.radial.UpdateStick(Delta, root.radial.stickY);
                else
                    root.radial.UpdateStick(root.radial.stickX, Delta);
                return true;
            }
        }
        if (Key == IK_JoyX)
        {
            HandleLeftStick(p, Delta, GamepadStickY);
            return false;
        }
        if (Key == IK_JoyY)
        {
            HandleLeftStick(p, GamepadStickX, Delta);
            return false;
        }
        if (Key == IK_JoyU || Key == IK_JoyV)
        {
            if (Key == IK_JoyV && Class'ControllerSettings'.Default.InvertLookY)
                Delta = -Delta;

            if (root != None && root.radial != None && root.radial.IsViewLocked())
            {
                if (Key == IK_JoyU)
                    root.radial.UpdateStick(Delta, root.radial.stickY);
                else
                    root.radial.UpdateStick(root.radial.stickX, Delta);
                return true;
            }

            if (root != None && root.activeNav != None && Key == IK_JoyV)
            {
                if (root.activeNav.HandleScroll(Delta))
                    return true;
            }
            if (root != None && root.activeNav != None && Key == IK_JoyU)
            {
                if (root.activeNav.HandleScrollX(Delta))
                    return true;
            }
        }
    }
    else if (Key == IK_Joy9)
    {
        // While a UI screen is foregrounded, let L-stick click pass through
        // to HXControllerRootWindow.VirtualKeyPressed (e.g. inventory Change Ammo).
        if (root != None && root.IsAnyUIForeground())
            return Super.KeyEvent(Key, Action, Delta);

        if (Action == IST_Press)
        {
            HandleCrouch(p, true);
            return true;
        }
        if (Action == IST_Release)
        {
            HandleCrouch(p, false);
            return true;
        }
    }
    else if (Key == IK_Joy5)
    {
        if (Action == IST_Press)
        {
            if (!bLBHeld && !bRBHeld && !p.RestrictInput()
                && root != None && !root.IsAnyUIForeground())
            {
                bLBHeld = true;
                if (root.radial != None)
                    root.radial.Open(root.radial.WM_Weapon);
                return true;
            }
            if (root != None && root.IsAnyUIForeground())
                return Super.KeyEvent(Key, Action, Delta);
            return true;
        }
        if (Action == IST_Release)
        {
            if (bLBHeld)
            {
                bLBHeld = false;
                if (root != None && root.radial != None)
                    root.radial.Close(true);
                return true;
            }
            if (root != None && root.IsAnyUIForeground())
                return Super.KeyEvent(Key, Action, Delta);
            return true;
        }
    }
    else if (Key == IK_Joy6)
    {
        if (Action == IST_Press)
        {
            if (!bLBHeld && !bRBHeld && !p.RestrictInput()
                && root != None && !root.IsAnyUIForeground())
            {
                bRBHeld = true;
                if (root.radial != None)
                    root.radial.Open(root.radial.WM_Aug);
                return true;
            }
            if (root != None && root.IsAnyUIForeground())
                return Super.KeyEvent(Key, Action, Delta);
            return true;
        }
        if (Action == IST_Release)
        {
            if (bRBHeld)
            {
                bRBHeld = false;
                if (root != None && root.radial != None)
                    root.radial.Close(true);
                return true;
            }
            if (root != None && root.IsAnyUIForeground())
                return Super.KeyEvent(Key, Action, Delta);
            return true;
        }
    }

    return Super.KeyEvent(Key, Action, Delta);
}

state Menuing
{
    function bool KeyEvent(EInputKey Key, EInputAction Action, FLOAT Delta)
    {
        local DeusExPlayer p;
        local HXControllerRootWindow root;

        if (Key == IK_Escape && Action == IST_Press && Viewport != None)
        {
            p = DeusExPlayer(Viewport.Actor);
            if (p != None)
            {
                root = HXControllerRootWindow(p.rootWindow);
                if (root != None && root.CloseGamepadKeyboard())
                    return true;
            }
        }
        if (Action == IST_Axis
            && (Key == IK_JoyX || Key == IK_JoyY
             || Key == IK_JoyU || Key == IK_JoyV))
            return global.KeyEvent(Key, Action, Delta);
        return Super.KeyEvent(Key, Action, Delta);
    }
}
