<#
.SYNOPSIS
Diagnoses Bluetooth devices and repairs related Windows services.
#>
[CmdletBinding(SupportsShouldProcess=$true)]
param(
    [switch]$Repair,
    [string]$LogRoot="$env:ProgramData\WindowsBluetoothRepair\Logs"
)

Set-StrictMode -Version 2.0
$ErrorActionPreference='Stop'
$runPath=Join-Path $LogRoot (Get-Date -Format 'yyyyMMdd_HHmmss')
$warnings=New-Object System.Collections.Generic.List[string]

function Test-Admin{
    $id=[Security.Principal.WindowsIdentity]::GetCurrent()
    (New-Object Security.Principal.WindowsPrincipal($id)).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}

try{
    if($env:OS -ne 'Windows_NT'){throw 'Windows is required.'}
    if($Repair -and -not(Test-Admin)){throw 'Run PowerShell as Administrator for repair mode.'}
    New-Item $runPath -ItemType Directory -Force|Out-Null

    if(Get-Command Get-PnpDevice -ErrorAction SilentlyContinue){
        Get-PnpDevice -Class Bluetooth -ErrorAction SilentlyContinue|
            Select-Object FriendlyName,Status,Class,InstanceId,Problem,Present|
            Export-Csv (Join-Path $runPath 'BluetoothDevices.csv') -NoTypeInformation
    }else{$warnings.Add('PnPDevice cmdlets are unavailable.')}

    Get-Service -ErrorAction SilentlyContinue|Where-Object{$_.Name -eq 'bthserv' -or $_.Name -like 'BluetoothUserService*'}|
        Select-Object Name,Status,StartType|
        Export-Csv (Join-Path $runPath 'BluetoothServices-Before.csv') -NoTypeInformation

    if($Repair -and $PSCmdlet.ShouldProcess('Bluetooth Windows services','Start or restart services')){
        $base=Get-Service bthserv -ErrorAction Stop
        Set-Service bthserv -StartupType Manual
        if($base.Status -eq 'Running'){Restart-Service bthserv -Force}else{Start-Service bthserv}
        Get-Service -ErrorAction SilentlyContinue|Where-Object Name -Like 'BluetoothUserService*'|ForEach-Object{
            try{if($_.Status -eq 'Running'){Restart-Service $_.Name -Force}else{Start-Service $_.Name}}catch{$warnings.Add("$($_.Name): $($_.Exception.Message)")}
        }
    }

    Get-Service -ErrorAction SilentlyContinue|Where-Object{$_.Name -eq 'bthserv' -or $_.Name -like 'BluetoothUserService*'}|
        Select-Object Name,Status,StartType|
        Export-Csv (Join-Path $runPath 'BluetoothServices-After.csv') -NoTypeInformation
    $warnings|Out-File (Join-Path $runPath 'Warnings.txt')

    if($warnings.Count -gt 0){Write-Host "[WARN] Completed with warnings. Logs: $runPath" -ForegroundColor Yellow;exit 2}
    Write-Host "[OK] Completed. Logs: $runPath" -ForegroundColor Green;exit 0
}catch{Write-Error $_.Exception.Message;exit 1}
