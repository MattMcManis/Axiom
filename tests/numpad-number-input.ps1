# Numpad / editing keys in number-only TextBoxes - regression tests (upstream issue #79)
#
# Runs against the built Axiom.exe under Windows PowerShell (.NET Framework 4.x, STA).
# Usage:
#   powershell -NoProfile -STA -ExecutionPolicy Bypass -File tests\numpad-number-input.ps1
#   powershell -NoProfile -STA -ExecutionPolicy Bypass -File tests\numpad-number-input.ps1 -Exe <path\to\Axiom.exe>

param(
    [string]$Exe = (Join-Path $PSScriptRoot '..\source\Axiom\Axiom\bin\Release\Axiom.exe')
)

$ErrorActionPreference = 'Stop'

if (-not (Test-Path -LiteralPath $Exe)) {
    Write-Host "Axiom.exe not found at '$Exe'. Build the solution first."
    exit 1
}

$Exe = (Resolve-Path -LiteralPath $Exe).Path
Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase
[void][Reflection.Assembly]::LoadFrom($Exe)

$script:failures = 0
$script:total = 0

function Assert-True([string]$Name, [bool]$Condition, [string]$Detail) {
    $script:total++
    if ($Condition) {
        Write-Host ("PASS  {0}" -f $Name)
    } else {
        $script:failures++
        Write-Host ("FAIL  {0} {1}" -f $Name, $Detail)
    }
}

$Key = [System.Windows.Input.Key]

# ------------------------- Pure key predicate -------------------------
$predicate = [Axiom.MainWindow].GetMethod('IsAllowedNumberKey', [Reflection.BindingFlags]'Public,Static')
Assert-True 'MainWindow exposes IsAllowedNumberKey predicate' ($predicate -ne $null) ''

if ($predicate -ne $null) {
    function Test-Key([System.Windows.Input.Key]$KeyValue, [bool]$Shift) {
        return [bool]$predicate.Invoke($null, [object[]]@($KeyValue, $Shift))
    }

    $topRow = 0..9 | ForEach-Object { [System.Enum]::Parse($Key, "D$_") }
    $numPad = 0..9 | ForEach-Object { [System.Enum]::Parse($Key, "NumPad$_") }

    $allTopRowAllowed = $true
    foreach ($k in $topRow) {
        if (-not (Test-Key $k $false)) { $allTopRowAllowed = $false; Write-Host "      top-row key $k unexpectedly rejected" }
    }
    Assert-True 'unshifted top-row digits 0-9 are allowed' $allTopRowAllowed ''

    $allNumPadAllowed = $true
    foreach ($k in $numPad) {
        if (-not (Test-Key $k $false)) { $allNumPadAllowed = $false; Write-Host "      numpad key $k unexpectedly rejected" }
    }
    Assert-True 'numpad digits 0-9 are allowed' $allNumPadAllowed ''

    $allShiftedTopRowBlocked = $true
    foreach ($k in $topRow) {
        if (Test-Key $k $true) { $allShiftedTopRowBlocked = $false; Write-Host "      Shift+$k unexpectedly allowed" }
    }
    Assert-True 'Shift + top-row digits (symbols) are blocked' $allShiftedTopRowBlocked ''

    Assert-True 'Backspace is allowed' (Test-Key $Key::Back $false) ''
    Assert-True 'Delete is allowed' (Test-Key $Key::Delete $false) ''
    Assert-True 'letter A is blocked' (-not (Test-Key $Key::A $false)) ''
    Assert-True 'period is blocked' (-not (Test-Key $Key::OemPeriod $false)) ''
    Assert-True 'comma is blocked' (-not (Test-Key $Key::OemComma $false)) ''
    Assert-True 'minus is blocked' (-not (Test-Key $Key::OemMinus $false)) ''
    Assert-True 'space is blocked' (-not (Test-Key $Key::Space $false)) ''
    Assert-True 'Enter is blocked' (-not (Test-Key $Key::Enter $false)) ''
    Assert-True 'Tab is blocked' (-not (Test-Key $Key::Tab $false)) ''
}

# ------------------------- Real handler behaviour -------------------------
$keyboard = [System.Windows.Input.Keyboard]::PrimaryDevice
$keyArgsCtor = [System.Windows.Input.KeyEventArgs].GetConstructor(
    [Reflection.BindingFlags]'Instance,NonPublic,Public',
    $null,
    [Type[]]@([System.Windows.Input.KeyboardDevice], [System.Windows.PresentationSource], [int], [System.Windows.Input.Key]),
    $null)
Assert-True 'KeyEventArgs constructor available for handler tests' ($keyArgsCtor -ne $null) ''

$hwndParams = New-Object System.Windows.Interop.HwndSourceParameters 'AxiomKeyTest'
$hwndParams.Width = 10
$hwndParams.Height = 10
$hwndSourceObj = New-Object System.Windows.Interop.HwndSource $hwndParams
$presentationSource = [System.Windows.PresentationSource]$hwndSourceObj

function Invoke-KeyHandler($TargetObject, [string]$MethodName, [System.Windows.Input.Key]$KeyValue) {
    $flags = [Reflection.BindingFlags]'Instance,NonPublic,Public'
    $method = $TargetObject.GetType().GetMethod($MethodName, $flags)
    if ($method -eq $null) { throw "handler $MethodName not found on $($TargetObject.GetType().Name)" }
    $args = [System.Windows.Input.KeyEventArgs]$keyArgsCtor.Invoke([object[]]@($keyboard, $presentationSource, [int]0, $KeyValue))
    $args.RoutedEvent = [System.Windows.Input.Keyboard]::KeyDownEvent
    if ($method.GetParameters().Count -eq 2) {
        $invokeArgs = New-Object object[] 2
        $invokeArgs[0] = $null
        $invokeArgs[1] = $args
    } else {
        $invokeArgs = [object[]]@($args)
    }
    $method.Invoke($TargetObject, $invokeArgs) | Out-Null
    return [bool]$args.Handled
}

try {
    $null = [System.Runtime.Serialization.FormatterServices]
    $mainWindow = [System.Runtime.Serialization.FormatterServices]::GetUninitializedObject([Axiom.MainWindow])
    $cropWindow = [System.Runtime.Serialization.FormatterServices]::GetUninitializedObject([Axiom.CropWindow])

    # Allow_Only_Number_Keys (used by Cut Start/End, Frame Start/End, CRF, bitrates, EQ, volume, tempo, threads)
    $numPadKeys = 0..9 | ForEach-Object { [System.Enum]::Parse($Key, "NumPad$_") }
    $numPadHandled = $false
    foreach ($k in $numPadKeys) {
        if (Invoke-KeyHandler $mainWindow 'Allow_Only_Number_Keys' $k) { $numPadHandled = $true; Write-Host "      numpad $k was blocked" }
    }
    Assert-True 'Allow_Only_Number_Keys accepts numpad digits' (-not $numPadHandled) ''

    Assert-True 'Allow_Only_Number_Keys accepts top-row D5' (-not (Invoke-KeyHandler $mainWindow 'Allow_Only_Number_Keys' $Key::D5)) ''
    Assert-True 'Allow_Only_Number_Keys accepts Backspace' (-not (Invoke-KeyHandler $mainWindow 'Allow_Only_Number_Keys' $Key::Back)) ''
    Assert-True 'Allow_Only_Number_Keys accepts Delete' (-not (Invoke-KeyHandler $mainWindow 'Allow_Only_Number_Keys' $Key::Delete)) ''
    Assert-True 'Allow_Only_Number_Keys blocks letter A' (Invoke-KeyHandler $mainWindow 'Allow_Only_Number_Keys' $Key::A) ''
    Assert-True 'Allow_Only_Number_Keys blocks period' (Invoke-KeyHandler $mainWindow 'Allow_Only_Number_Keys' $Key::OemPeriod) ''
    Assert-True 'Allow_Only_Number_Keys blocks space' (Invoke-KeyHandler $mainWindow 'Allow_Only_Number_Keys' $Key::Space) ''

    # Crop window numeric fields
    foreach ($handler in @('tbxVideo_Crop_Width_KeyDown', 'tbxVideo_Crop_Height_KeyDown', 'tbxVideo_Crop_X_KeyDown', 'tbxVideo_Crop_Y_KeyDown')) {
        Assert-True "$handler accepts NumPad5" (-not (Invoke-KeyHandler $cropWindow $handler $Key::NumPad5)) ''
        Assert-True "$handler accepts D5" (-not (Invoke-KeyHandler $cropWindow $handler $Key::D5)) ''
        Assert-True "$handler accepts Backspace" (-not (Invoke-KeyHandler $cropWindow $handler $Key::Back)) ''
        Assert-True "$handler blocks letter A" (Invoke-KeyHandler $cropWindow $handler $Key::A) ''
    }

    # Editable Frame Rate / Speed combos
    Assert-True 'cboVideo_FrameRate_KeyDown accepts NumPad5' (-not (Invoke-KeyHandler $mainWindow 'cboVideo_FrameRate_KeyDown' $Key::NumPad5)) ''
    Assert-True 'cboVideo_FrameRate_KeyDown accepts D5' (-not (Invoke-KeyHandler $mainWindow 'cboVideo_FrameRate_KeyDown' $Key::D5)) ''
    Assert-True 'cboVideo_FrameRate_KeyDown accepts Backspace' (-not (Invoke-KeyHandler $mainWindow 'cboVideo_FrameRate_KeyDown' $Key::Back)) ''
    Assert-True 'cboVideo_FrameRate_KeyDown blocks letter A' (Invoke-KeyHandler $mainWindow 'cboVideo_FrameRate_KeyDown' $Key::A) ''
    Assert-True 'cboVideo_Speed_KeyDown accepts NumPad5' (-not (Invoke-KeyHandler $mainWindow 'cboVideo_Speed_KeyDown' $Key::NumPad5)) ''
    Assert-True 'cboVideo_Speed_KeyDown accepts Backspace' (-not (Invoke-KeyHandler $mainWindow 'cboVideo_Speed_KeyDown' $Key::Back)) ''
    Assert-True 'cboVideo_Speed_KeyDown blocks letter A' (Invoke-KeyHandler $mainWindow 'cboVideo_Speed_KeyDown' $Key::A) ''
}
finally {
    if ($hwndSourceObj -ne $null) { $hwndSourceObj.Dispose() }
}

Write-Host ''
Write-Host ("{0} checks, {1} failed" -f $script:total, $script:failures)
if ($script:failures -gt 0) { exit 1 }
exit 0