<#
.SYNOPSIS
  Removes bundled Windows apps, ads and telemetry. Keeps Microsoft Defender and Windows Update.
.EXAMPLE
  .\Debloat.ps1 -WhatIf        Show what would change, change nothing.
.EXAMPLE
  .\Debloat.ps1 -KeepOneDrive -KeepXbox
.EXAMPLE
  .\Debloat.ps1 -Undo          Put settings and services back.
#>
[CmdletBinding(SupportsShouldProcess)]
param(
  [switch]$KeepOneDrive,
  [switch]$KeepXbox,
  [switch]$Undo,
  [switch]$Yes,
  [switch]$SkipRestorePoint
)
$ProgressPreference = 'SilentlyContinue'

$identity = [Security.Principal.WindowsIdentity]::GetCurrent()
if (-not ([Security.Principal.WindowsPrincipal]$identity).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
  Write-Host 'Please run this from PowerShell opened as Administrator.' -ForegroundColor Red
  exit 1
}

$apps = @(
  'Microsoft.549981C3F5F10'            # Cortana
  'Microsoft.BingNews'
  'Microsoft.BingWeather'
  'Microsoft.GetHelp'
  'Microsoft.Getstarted'               # Tips
  'Microsoft.Microsoft3DViewer'
  'Microsoft.MicrosoftOfficeHub'
  'Microsoft.MicrosoftSolitaireCollection'
  'Microsoft.MicrosoftStickyNotes'
  'Microsoft.MixedReality.Portal'
  'Microsoft.Office.OneNote'
  'Microsoft.People'
  'Microsoft.SkypeApp'
  'Microsoft.Wallet'
  'Microsoft.WindowsAlarms'
  'microsoft.windowscommunicationsapps' # Mail and Calendar
  'Microsoft.WindowsFeedbackHub'
  'Microsoft.WindowsMaps'
  'Microsoft.WindowsSoundRecorder'
  'Microsoft.YourPhone'                # Phone Link
  'Microsoft.ZuneMusic'
  'Microsoft.ZuneVideo'
  'Clipchamp.Clipchamp'
  'MicrosoftTeams'
  'Microsoft.Todos'
  'Microsoft.PowerAutomateDesktop'
)
$xboxApps = 'Microsoft.GamingApp', 'Microsoft.Xbox.TCUI', 'Microsoft.XboxApp', 'Microsoft.XboxGameOverlay',
            'Microsoft.XboxGamingOverlay', 'Microsoft.XboxIdentityProvider', 'Microsoft.XboxSpeechToTextOverlay'

# Name = the start type Windows ships with, used by -Undo
$services = [ordered]@{ DiagTrack = 'Automatic'; dmwappushservice = 'Manual'; MapsBroker = 'Automatic'; RetailDemo = 'Manual' }
$xboxServices = [ordered]@{ XblAuthManager = 'Manual'; XblGameSave = 'Manual'; XboxGipSvc = 'Manual'; XboxNetApiSvc = 'Manual' }

$cdm = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager'
$settings = @(
  , @('HKLM:\SOFTWARE\Policies\Microsoft\Windows\CloudContent', 'DisableWindowsConsumerFeatures', 1)
  , @('HKLM:\SOFTWARE\Policies\Microsoft\Windows\DataCollection', 'AllowTelemetry', 0)
  , @('HKLM:\SOFTWARE\Policies\Microsoft\Windows\Windows Search', 'AllowCortana', 0)
  , @('HKLM:\SOFTWARE\Policies\Microsoft\Windows\Windows Feeds', 'EnableFeeds', 0)
  , @('HKLM:\SOFTWARE\Policies\Microsoft\Edge', 'StartupBoostEnabled', 0)
  , @('HKLM:\SOFTWARE\Policies\Microsoft\Edge', 'BackgroundModeEnabled', 0)
  , @('HKCU:\Software\Policies\Microsoft\Windows\Explorer', 'DisableSearchBoxSuggestions', 1)
  , @('HKCU:\Software\Microsoft\Windows\CurrentVersion\AdvertisingInfo', 'Enabled', 0)
)
foreach ($name in 'SilentInstalledAppsEnabled', 'SystemPaneSuggestionsEnabled', 'SoftLandingEnabled',
                  'PreInstalledAppsEnabled', 'OemPreInstalledAppsEnabled', 'SubscribedContent-338388Enabled',
                  'SubscribedContent-338389Enabled', 'SubscribedContent-310093Enabled') {
  $settings += , @($cdm, $name, 0)
}
if (-not $KeepXbox) {
  $apps += $xboxApps
  foreach ($k in $xboxServices.Keys) { $services[$k] = $xboxServices[$k] }
  $settings += , @('HKLM:\SOFTWARE\Policies\Microsoft\Windows\GameDVR', 'AllowGameDVR', 0)
}

if (-not $Yes -and -not $WhatIfPreference) {
  $verb = if ($Undo) { 'restore the default settings' } else { 'remove apps and change settings' }
  if ((Read-Host "This will $verb on this PC. Type YES to continue") -cne 'YES') { 'Nothing changed.'; exit 0 }
}

if ($Undo) {
  foreach ($s in $settings) {
    if ((Test-Path $s[0]) -and $PSCmdlet.ShouldProcess("$($s[0])\$($s[1])", 'Remove setting')) {
      Remove-ItemProperty -Path $s[0] -Name $s[1] -ErrorAction SilentlyContinue
    }
  }
  foreach ($k in $services.Keys) {
    if ((Get-Service $k -ErrorAction SilentlyContinue) -and $PSCmdlet.ShouldProcess($k, "Set start type $($services[$k])")) {
      Set-Service $k -StartupType $services[$k] -ErrorAction SilentlyContinue
    }
  }
  'Settings and services restored. Reinstall removed apps from the Microsoft Store. Restart the PC.'
  exit 0
}

if (-not $SkipRestorePoint -and $PSCmdlet.ShouldProcess('C:\', 'Create restore point')) {
  try {
    Enable-ComputerRestore -Drive 'C:\' -ErrorAction Stop
    Checkpoint-Computer -Description 'before-debloat' -RestorePointType MODIFY_SETTINGS -ErrorAction Stop -WarningVariable warn -WarningAction SilentlyContinue
    if ($warn) { Write-Host 'No new restore point: Windows allows one per 24 hours. The earlier one remains.' -ForegroundColor Yellow }
    else { 'Restore point created.' }
  } catch {
    Write-Host "Could not create a restore point: $($_.Exception.Message)" -ForegroundColor Red
    Write-Host 'Stopped. Run again with -SkipRestorePoint to continue without one.'
    exit 1
  }
}

$failed = 0
'--- Apps'
$installed = Get-AppxPackage -AllUsers
$provisioned = Get-AppxProvisionedPackage -Online
foreach ($app in $apps) {
  $pkg = $installed | Where-Object Name -eq $app
  $pro = $provisioned | Where-Object DisplayName -eq $app
  if (-not ($pkg -or $pro) -or -not $PSCmdlet.ShouldProcess($app, 'Remove app')) { continue }
  try {
    if ($pro) { $pro | Remove-AppxProvisionedPackage -Online -AllUsers -ErrorAction Stop | Out-Null }
    $left = Get-AppxPackage -AllUsers -Name $app
    if ($left) { $left | Remove-AppxPackage -AllUsers -ErrorAction Stop }
    "removed $app"
  } catch { $failed++; Write-Host "failed  $app : $($_.Exception.Message)" -ForegroundColor Yellow }
}

if (-not $KeepOneDrive -and $PSCmdlet.ShouldProcess('OneDrive', 'Uninstall (files in the OneDrive folder are kept)')) {
  '--- OneDrive'
  Stop-Process -Name OneDrive -Force -ErrorAction SilentlyContinue
  $setup = "$env:SystemRoot\SysWOW64\OneDriveSetup.exe", "$env:SystemRoot\System32\OneDriveSetup.exe" |
    Where-Object { Test-Path $_ } | Select-Object -First 1
  if ($setup) { Start-Process $setup '/uninstall' -Wait }
  foreach ($key in 'HKCU:', 'Registry::HKEY_USERS\S-1-5-19', 'Registry::HKEY_USERS\S-1-5-20') {
    Remove-ItemProperty "$key\Software\Microsoft\Windows\CurrentVersion\Run" -Name OneDrive, OneDriveSetup -ErrorAction SilentlyContinue
  }
  'done'
}

'--- Settings'
foreach ($s in $settings) {
  if ($PSCmdlet.ShouldProcess("$($s[0])\$($s[1])", "Set to $($s[2])")) {
    try {
      if (-not (Test-Path $s[0])) { New-Item $s[0] -Force -ErrorAction Stop | Out-Null }
      New-ItemProperty $s[0] -Name $s[1] -Value $s[2] -PropertyType DWord -Force -ErrorAction Stop | Out-Null
    } catch { $failed++; Write-Host "failed  $($s[1]) : $($_.Exception.Message)" -ForegroundColor Yellow }
  }
}
'--- Services'
foreach ($k in $services.Keys) {
  if ((Get-Service $k -ErrorAction SilentlyContinue) -and $PSCmdlet.ShouldProcess($k, 'Disable service')) {
    Stop-Service $k -Force -ErrorAction SilentlyContinue
    try { Set-Service $k -StartupType Disabled -ErrorAction Stop; "disabled $k" }
    catch { $failed++; Write-Host "failed  $k : $($_.Exception.Message)" -ForegroundColor Yellow }
  }
}
$d = Get-MpComputerStatus -ErrorAction SilentlyContinue
if ($d) { "Defender: antivirus=$($d.AntivirusEnabled) realtime=$($d.RealTimeProtectionEnabled)" }
"Finished with $failed failure(s). Restart the PC."
