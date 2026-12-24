# Debloat, keep Defender

A small, readable PowerShell script that removes the apps, ads and telemetry that come with Windows.
It leaves Microsoft Defender, Windows Update and the Microsoft Store alone. Free and open source (MIT).

## Use it

1. Download this repository (**Code > Download ZIP**) and extract it.
2. Read `Debloat.ps1`. Never run a script as administrator without knowing what it does.
3. Double-click `Run.bat`, accept the administrator prompt, and type `YES`.
4. Restart the PC.

Or from PowerShell opened as Administrator, in the extracted folder:

```powershell
Set-ExecutionPolicy -Scope Process Bypass
.\Debloat.ps1 -WhatIf        # preview, changes nothing
.\Debloat.ps1                # run
.\Debloat.ps1 -KeepOneDrive -KeepXbox
.\Debloat.ps1 -Undo          # restore settings and services
```

## What it does

- **Removes apps:** Cortana, News, Weather, Get Help, Tips, 3D Viewer, Office hub, Solitaire, Sticky Notes,
  Mixed Reality Portal, OneNote, People, Skype, Wallet, Alarms, Mail and Calendar, Feedback Hub, Maps,
  Sound Recorder, Phone Link, Groove/Media Player, Movies & TV, Clipchamp, Teams (consumer), To Do,
  Power Automate, and the Xbox apps.
- **Uninstalls OneDrive** (unless `-KeepOneDrive`).
- **Turns off** suggested apps, Start menu suggestions, the advertising ID, web results in search, Cortana,
  News and Interests, Game DVR, and Edge running in the background.
- **Disables services:** telemetry, offline maps, retail demo and Xbox.

## What it keeps

Defender, Windows Update, Microsoft Store, winget, Edge, Photos, Paint, Calculator, Camera, Snip & Sketch,
media codecs, drivers and hardware vendor tools. Your files are not deleted.

## Before you run it

- Deleting Sticky Notes, Mail or OneNote can lose data stored only inside those apps. Sync or export first.
- A restore point is created first. It does not reliably bring removed Store apps back; reinstall those from
  the Store.
- On Home and Pro editions Windows treats telemetry level 0 as "required data only".
- `-Undo` restores Windows defaults, not any custom values you had before. It does not reinstall apps or OneDrive.
- Windows may bring some apps back after a feature update. Run the script again if so.

## Tested on

Windows 10 Pro 22H2 (build 19045). Windows 11 is not tested yet; reports and pull requests are welcome.

---
Powered by [OpenLoop](https://openloop.in)
