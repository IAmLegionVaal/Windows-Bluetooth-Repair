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

function Get-BluetoothService{
    @(Get-Service -ErrorAction SilentlyContinue|Where-Object{
        $_.Name -eq 'bthserv' -or $_.Name -like 'BluetoothUserService*'
    })
}

try{
    if($env:OS -ne 'Windows_NT'){throw 'Windows is required.'}
    if($Repair -and -not(Test-Admin)){throw 'Run PowerShell as Administrator for repair mode.'}
    New-Item $runPath -ItemType Directory -Force|Out-Null

    if(Get-Command Get-PnpDevice -ErrorAction SilentlyContinue){
        Get-PnpDevice -Class Bluetooth -ErrorAction SilentlyContinue|
            Select-Object FriendlyName,Status,Class,InstanceId,Problem,Present|
            Export-Csv (Join-Path $runPath 'BluetoothDevices-Before.csv') -NoTypeInformation
    }else{$warnings.Add('PnPDevice cmdlets are unavailable.')}

    Get-BluetoothService|Select-Object Name,Status,StartType|
        Export-Csv (Join-Path $runPath 'BluetoothServices-Before.csv') -NoTypeInformation

    if($Repair -and $PSCmdlet.ShouldProcess('Bluetooth Windows services','Start or restart services')){
        $base=Get-Service bthserv -ErrorAction Stop
        Set-Service bthserv -StartupType Manual -ErrorAction Stop
        if($base.Status -eq 'Running'){
            Restart-Service bthserv -Force -ErrorAction Stop
        }else{
            Start-Service bthserv -ErrorAction Stop
        }
        (Get-Service bthserv -ErrorAction Stop).WaitForStatus('Running',[TimeSpan]::FromSeconds(30))

        Get-BluetoothService|Where-Object Name -Like 'BluetoothUserService*'|ForEach-Object{
            try{
                if($_.StartType -ne 'Disabled'){
                    if($_.Status -eq 'Running'){Restart-Service $_.Name -Force -ErrorAction Stop}
                    else{Start-Service $_.Name -ErrorAction Stop}
                }
            }catch{$warnings.Add("$($_.Name): $($_.Exception.Message)")}
        }
    }

    $after=Get-BluetoothService
    $after|Select-Object Name,Status,StartType|
        Export-Csv (Join-Path $runPath 'BluetoothServices-After.csv') -NoTypeInformation
    if(Get-Command Get-PnpDevice -ErrorAction SilentlyContinue){
        Get-PnpDevice -Class Bluetooth -ErrorAction SilentlyContinue|
            Select-Object FriendlyName,Status,Class,InstanceId,Problem,Present|
            Export-Csv (Join-Path $runPath 'BluetoothDevices-After.csv') -NoTypeInformation
    }

    if($Repair){
        $baseAfter=$after|Where-Object Name -eq 'bthserv'|Select-Object -First 1
        if(-not $baseAfter){$warnings.Add('Bluetooth Support Service was not found after repair.')}
        elseif($baseAfter.Status -ne 'Running'){$warnings.Add('Bluetooth Support Service is not running after repair.')}
    }

    $warnings|Out-File (Join-Path $runPath 'Warnings.txt') -Encoding UTF8
    if($warnings.Count -gt 0){Write-Host "[WARN] Completed with warnings. Logs: $runPath" -ForegroundColor Yellow;exit 2}
    Write-Host "[OK] Completed. Logs: $runPath" -ForegroundColor Green;exit 0
}catch{Write-Error $_.Exception.Message;exit 1}
