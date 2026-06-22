# Windows Bluetooth Repair

> **Testing note:** This was tested by me to be working. User experience may vary.

## One-click use

1. Download and extract the repository.
2. Double-click `Run-OneClick.bat`.
3. Approve the Windows administrator prompt.
4. The launcher restores the Bluetooth Support Service and related available services directly—there is no menu.
5. Review the exit code and logs in `C:\ProgramData\WindowsBluetoothRepair\Logs`.

Included script: `Repair-WindowsBluetooth.ps1`

## PowerShell usage

```powershell
.\Repair-WindowsBluetooth.ps1
.\Repair-WindowsBluetooth.ps1 -Repair
.\Repair-WindowsBluetooth.ps1 -Repair -WhatIf
```

The default mode reports Bluetooth devices and services. Repair mode starts or restarts the related Windows services and verifies the core service afterward. Drivers and paired-device records are not removed.

Exit codes: `0` success, `1` fatal error, `2` warnings.

Connected Bluetooth devices may briefly disconnect during service recovery. MIT License.
