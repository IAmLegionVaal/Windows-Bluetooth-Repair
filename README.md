# Windows Bluetooth Repair

> **Testing note:** This was tested by me to be working. User experience may vary.

Included script: `Repair-WindowsBluetooth.ps1`

```powershell
.\Repair-WindowsBluetooth.ps1
.\Repair-WindowsBluetooth.ps1 -Repair
.\Repair-WindowsBluetooth.ps1 -Repair -WhatIf
```

The default mode reports Bluetooth devices and services. Repair mode starts or restarts the related Windows services. Drivers and paired-device records are not removed.

Logs: `C:\ProgramData\WindowsBluetoothRepair\Logs`

Exit codes: `0` success, `1` fatal error, `2` warnings.

Use at your own risk. Connected Bluetooth devices may briefly disconnect during service restart.

MIT License.
