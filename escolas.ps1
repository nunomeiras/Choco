
powercfg -h off

choco feature enable -n allowGlobalConfirmation --yes
choco install adobereader --yes
choco install 7zip --yes
choco install firefox --yes
choco install googlechrome --ignore-checksums --yes
choco install notepadplusplus.install --yes
choco install jre8 --yes
choco install paint.net --yes
choco install pdf24 --yes
choco install vlc --yes
choco install zoom --yes
choco install vcredist-all 
choco install scratch --yes
choco install glpi-agent --install-arguments="SERVER=https://glpi.cm-penela.pt/ TAG=Escolas RUNNOW=1"
choco install microsoft-teams-new-bootstrapper --yes
choco install choco-upgrade-all-at-startup


Write-Host -ForegroundColor Cyan "Procurando pen USB com Office..."

$OfficeInstalled = $false

$Drives = Get-Volume | Where-Object {
    $_.DriveType -eq 'Removable' -and $_.DriveLetter
}


foreach ($Drive in $Drives) {
    $Path = "$($Drive.DriveLetter):\Office\setup.exe"
    $Config = "$($Drive.DriveLetter):\Office\install.xml"

    if (Test-Path $Path) {
        Write-Host -ForegroundColor Green "Office encontrado em $Path"

        if (Test-Path $Config) {
            Write-Host "Instalando Office com config.xml..."
            Start-Process -FilePath $Path -ArgumentList "/configure `"$Config`"" -Wait
        }
        else {
            Write-Host "Instalando Office modo default..."
            Start-Process -FilePath $Path -ArgumentList "/quiet" -Wait
        }

        $OfficeInstalled = $true
        break
    }
}

if (-not $OfficeInstalled) {
    Write-Host -ForegroundColor Yellow "Nenhuma instalação do Office encontrada na pen."
}

## tarefa actualizar choco software

$taskAction = New-ScheduledTaskAction –Execute 'cmd.exe' -Argument '/c choco upgrade all -Y'
$taskTrigger = New-ScheduledTaskTrigger -AtStartup
$taskUserPrincipal = New-ScheduledTaskPrincipal -UserId 'NT AUTHORITY\SYSTEM'
$taskSettings = New-ScheduledTaskSettingsSet -Compatibility Win8

# Set up the task, and register it
$task = New-ScheduledTask -Action $taskAction -Principal $taskUserPrincipal -Trigger $taskTrigger -Settings $taskSettings
Register-ScheduledTask -TaskName 'Run a Choco Upgrade All at Startup' -InputObject $task -Force

## Tarefa atualizar windows
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
Install-PackageProvider -Name NuGet -MinimumVersion 2.8.5.201 -Force -Confirm:$false
Set-PSRepository -Name "PSGallery" -InstallationPolicy Trusted
Install-Module -Name PSWindowsUpdate -Force -Confirm:$false

$taskAction = New-ScheduledTaskAction –Execute 'powershell.exe' -Argument '-NonInteractive Get-WindowsUpdate -AcceptAll -Install'
$taskTrigger = New-ScheduledTaskTrigger -AtStartup
$taskUserPrincipal = New-ScheduledTaskPrincipal -UserId 'NT AUTHORITY\SYSTEM'
$taskSettings = New-ScheduledTaskSettingsSet -Compatibility Win8

# Set up the task, and register it
$task = New-ScheduledTask -Action $taskAction -Principal $taskUserPrincipal -Trigger $taskTrigger -Settings $taskSettings
Register-ScheduledTask -TaskName 'Run Windows updates Startup' -InputObject $task -Force

##tarefa para desligar computador 23H
# Define the action (runs gpupdate /force, then reboots immediately)
$Action = New-ScheduledTaskAction -Execute "cmd.exe" -Argument "/c gpupdate /force && shutdown /r /f /t 0"

# Set the one-time trigger
$Trigger = New-ScheduledTaskTrigger -Daily -At "23:00"

# Run with highest privileges as SYSTEM (no user login required)
$Principal = New-ScheduledTaskPrincipal -UserId "SYSTEM" -LogonType ServiceAccount -RunLevel Highest

# Register the task
Register-ScheduledTask -TaskName "GPUpdate_And_Reboot" -Action $Action -Trigger $Trigger -Principal $Principal -Description "Forces Group Policy update and reboots the system."


##tarefa para gpupdate ao desligar
# Define the action (runs gpupdate /force, then reboots immediately)
$Action = New-ScheduledTaskAction -Execute "cmd.exe" -Argument "/c gpupdate /force"

# Set the one-time trigger
$Trigger = New-ScheduledTaskTrigger -Daily -AtShudown

# Run with highest privileges as SYSTEM (no user login required)
$Principal = New-ScheduledTaskPrincipal -UserId "SYSTEM" -LogonType ServiceAccount -RunLevel Highest

# Register the task
Register-ScheduledTask -TaskName "GPUpdate_And_Reboot" -Action $Action -Trigger $Trigger -Principal $Principal -Description "Forces Group Policy update."






# Rename PC
$Serial = (Get-CimInstance Win32_BIOS).SerialNumber
$Suffix = $Serial.Substring($Serial.Length - 5)
$NewName = "CMP-$Suffix"

Rename-Computer -NewName $NewName -Force

## Enable net framework 3.5
Enable-WindowsOptionalFeature -Online -FeatureName "NetFx3" -All

Restart-Computer -force



