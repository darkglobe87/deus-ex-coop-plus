//=============================================================================
// HXComputerScreenSecurityNav — sub-controller for HXComputerScreenSecurity.
//
// Implements analog R-stick camera pan and LT/RT zoom directly via
// HXPlayerPawn.HXUpdateCameraRotation() + ViewportWindow.SetFOVAngle() so no
// modification to HX.u is required and camera rotation replicates in co-op.
//=============================================================================
class HXComputerScreenSecurityNav extends ComputerScreenNavSub;

const NUM_ROWS   = 5;
const ROW_CAMERA = 4;

var int rowIndex;
var int cameraIndex;

var float rx, ry, lt, rt;

var const float panSpeed;
var const float zoomSpeed;

function int CameraIndexOf(HXComputerScreenSecurity sec, HXComputerSecurityCameraWindow cam)
{
    local int i;

    if (cam == None)
        return -1;
    for (i = 0; i < 3; i++)
    {
        if (sec.winCameras[i] == cam)
            return i;
    }
    return -1;
}

function bool RowNavigable(HXComputerScreenSecurity sec, int row)
{
    local HXComputerCameraUIChoice choice;

    if (row == ROW_CAMERA)
        return true;
    choice = sec.choiceWindows[row];
    return choice != None
        && choice.btnAction != None
        && choice.IsSensitive()
        && choice.btnAction.IsSensitive();
}

function int FirstNavigableRow(HXComputerScreenSecurity sec)
{
    local int i;

    for (i = 0; i < ROW_CAMERA; i++)
    {
        if (RowNavigable(sec, i))
            return i;
    }
    return ROW_CAMERA;
}

function FocusRow(HXComputerScreenSecurity sec)
{
    focusIndex = rowIndex;

    if (rowIndex == ROW_CAMERA)
    {
        if (sec.winCameras[cameraIndex] != None)
        {
            sec.SelectCamera(sec.winCameras[cameraIndex]);
            focused = sec.winCameras[cameraIndex];
            if (screen != None
                && sec.winCameras[cameraIndex].btnCamera != None)
                screen.SetFocusWindow(sec.winCameras[cameraIndex].btnCamera);
            class'HXControllerDebug'.static.NavLog(
                "DXC-TERM SEC-CAMERA idx=" $ string(cameraIndex));
        }
        else
        {
            ClearFocus();
        }
        return;
    }

    if (sec.choiceWindows[rowIndex] != None
        && sec.choiceWindows[rowIndex].btnAction != None)
    {
        SetFocus(sec.choiceWindows[rowIndex].btnAction);
    }
}

function OnEnter(HXComputerUIWindow s)
{
    local HXComputerScreenSecurity sec;

    Super.OnEnter(s);

    rx = 0; ry = 0; lt = 0; rt = 0;

    sec = HXComputerScreenSecurity(s);
    if (sec == None)
        return;
    if (sec.choiceWindows[0] == None || sec.winCameras[0] == None)
        return;

    rowIndex = FirstNavigableRow(sec);
    cameraIndex = CameraIndexOf(sec, sec.selectedCamera);
    if (cameraIndex < 0)
        cameraIndex = 0;

    FocusRow(sec);
    class'HXControllerDebug'.static.NavLog("DXC-TERM SEC-ENTER");
}

function bool HandleDPad(int dx, int dy)
{
    local HXComputerScreenSecurity sec;
    local int newRow, steps;

    sec = HXComputerScreenSecurity(screen);
    if (sec == None)
        return true;

    if (dy != 0)
    {
        newRow = rowIndex;
        for (steps = 0; steps < NUM_ROWS; steps++)
        {
            newRow = (newRow + dy + NUM_ROWS) % NUM_ROWS;
            if (RowNavigable(sec, newRow))
                break;
        }
        rowIndex = newRow;

        if (rowIndex == ROW_CAMERA)
        {
            cameraIndex = CameraIndexOf(sec, sec.selectedCamera);
            if (cameraIndex < 0)
                cameraIndex = 0;
        }
        FocusRow(sec);
        class'HXControllerDebug'.static.NavLog(
            "DXC-TERM SEC-DPAD row=" $ string(rowIndex));
        return true;
    }

    if (dx != 0 && rowIndex == ROW_CAMERA)
    {
        cameraIndex = Clamp(cameraIndex + dx, 0, 2);
        FocusRow(sec);
        return true;
    }

    return true;
}

function bool HandleActivate(byte button)
{
    local HXComputerScreenSecurity sec;
    local MenuUIChoiceButton btn;

    if (button != 200)
        return true;

    sec = HXComputerScreenSecurity(screen);
    if (sec == None)
        return true;

    if (rowIndex == ROW_CAMERA)
        return true;

    if (sec.choiceWindows[rowIndex] != None)
        btn = sec.choiceWindows[rowIndex].btnAction;

    if (RowNavigable(sec, rowIndex) && btn != None)
    {
        btn.PressButton();
        class'HXControllerDebug'.static.NavLog(
            "DXC-TERM SEC-CHOICE idx=" $ string(rowIndex) $ " sensitive=True");
    }
    else
    {
        class'HXControllerDebug'.static.NavLog(
            "DXC-TERM SEC-CHOICE idx=" $ string(rowIndex) $ " sensitive=False");
    }
    return true;
}

function bool GetFocusedRect(out float x, out float y, out float w, out float h)
{
    local Window root;
    local float lx, ly;

    if (rowIndex != ROW_CAMERA || focused == None)
        return false;

    root = focused.GetRootWindow();
    if (root == None)
        return false;
    lx = 0;
    ly = 0;
    focused.ConvertCoordinates(focused, lx, ly, root, x, y);
    w = focused.width;
    h = focused.height;
    return true;
}

function bool HandleScroll(float v)
{
    ry = v;
    return true;
}

function bool HandleScrollX(float v)
{
    rx = v;
    return true;
}

function bool HandleTrigger(int side, float value)
{
    if (side == 0)
        lt = value;
    else
        rt = value;
    return true;
}

function ClearAxisCache()
{
    rx = 0;
    ry = 0;
    lt = 0;
    rt = 0;
}

function OnTick(float deltaSeconds)
{
    local HXComputerScreenSecurity sec;
    local float dYaw, dPitch, dFov, fov;
    local Rotator rot;

    sec = HXComputerScreenSecurity(screen);
    if (sec == None || sec.selectedCamera == None)
        return;
    if (sec.selectedCamera.camera == None || sec.selectedCamera.winCamera == None)
        return;

    fov = sec.selectedCamera.winCamera.fov;

    dYaw   = (rx / 1000.0) * panSpeed * deltaSeconds;
    dPitch = (ry / 1000.0) * panSpeed * deltaSeconds;
    if (Class'ControllerSettings'.Default.InvertLookY)
        dPitch = -dPitch;

    if (dYaw != 0.0 || dPitch != 0.0)
    {
        rot = sec.selectedCamera.camera.DesiredRotation;
        rot.Yaw   += int(dYaw * (fov / 90.0));
        rot.Pitch += int(dPitch * (fov / 90.0));
        if (sec.PlayerPawn != None)
            sec.PlayerPawn.HXUpdateCameraRotation(sec.selectedCamera.camera, rot);
    }

    dFov = ((lt - rt) / 1000.0) * zoomSpeed * deltaSeconds;
    if (dFov != 0.0)
    {
        fov = FClamp(fov + dFov, 5.0, 90.0);
        sec.selectedCamera.winCamera.SetFOVAngle(fov);
    }
}

function bool BuildHints(MenuNavController nav)
{
    local HXNetworkTerminalNavController term;

    if (rowIndex != ROW_CAMERA)
        nav.AddHint("a", "Toggle");
    nav.AddHint("rs", "Pan");
    nav.AddHint("lt", "Zoom out");
    nav.AddHint("rt", "Zoom in");

    term = HXNetworkTerminalNavController(nav);
    if (term != None && (term.IsPanePresent(1) || term.IsPanePresent(2)))
    {
        nav.AddHint("lb", "Prev pane");
        nav.AddHint("rb", "Next pane");
    }
    nav.AddHint("b", "Logout");
    return true;
}

defaultproperties
{
    panSpeed=22000.000000
    zoomSpeed=45.000000
}
