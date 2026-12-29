@echo off
if /i "%~1"=="monitor" goto MONITOR_CONNECTIONS

chcp 65001 >nul
color 0A
title

:: Request administrator privileges
net session >nul 2>&1
if %errorlevel% neq 0 (
    powershell -NoProfile -Command "Start-Process -FilePath '%~f0' -Verb RunAs"
    exit /b
)



:MENU
cls
echo.
echo  ███████╗██╗██╗  ██╗     ██████╗ ██████╗ ██████╗ ███████╗
echo  ██╔════╝╚═╝╚██╗██╔╝    ██╔════╝██╔═══██╗██╔══██╗██╔════╝
echo  █████╗  ██╗ ╚███╔╝     ██║     ██║   ██║██║  ██║█████╗  
echo  ██╔══╝  ██║ ██╔██╗     ██║     ██║   ██║██║  ██║██╔══╝  
echo  ██║     ██║██╔╝ ██╗    ╚██████╗╚██████╔╝██████╔╝███████╗
echo  ╚═╝     ╚═╝╚═╝  ╚═╝     ╚═════╝ ╚═════╝ ╚═════╝ ╚══════╝
echo.
echo 1. Repair Windows
echo 2. Clean temporary files
echo 3. Delete Inbound and Outbound FIREWALL RULES
echo 4. Enable FIREWALL (Smart settings)
echo 5. Open Local Security Policy (secpol.msc)
echo 6. Monitor TCP/UDP connections
echo 0. Exit
echo.
set /p "choice=Enter your choice: "

if "%choice%"=="1" goto REPAIR
if "%choice%"=="2" goto CLEAN
if "%choice%"=="3" goto DELETE_FIREWALL_RULES
if "%choice%"=="4" goto FIREWALL_POLICY
if "%choice%"=="5" goto OPEN_SECPOL
if "%choice%"=="6" start "Connection Monitor" powershell -NoProfile -ExecutionPolicy Bypass -Command " $host.UI.RawUI.WindowTitle='Connection Monitor'; $host.UI.RawUI.ForegroundColor='Red'; $host.UI.RawUI.BackgroundColor='Black'; Clear-Host; & '%~f0' monitor"
if "%choice%"=="0" exit /b

echo.
echo Invalid choice.
pause
goto MENU


:REPAIR
cls
echo Starting Windows repair...
echo.

echo [1/3] Repairing the Windows image with DISM...
DISM /Online /Cleanup-Image /RestoreHealth
if errorlevel 1 (
    echo Warning: DISM did not complete successfully.
) else (
    echo DISM completed.
)

echo.
echo [2/3] Scanning system files with SFC...
sfc /scannow
if errorlevel 1 (
    echo Warning: SFC found issues or could not complete the scan.
) else (
    echo SFC scan completed.
)

echo.
echo [3/3] Scanning and repairing drive C...
echo CHKDSK may ask to schedule the scan for the next restart.
chkdsk C: /f /r

echo.
echo Repair process completed.
pause
goto MENU


:CLEAN
cls
echo Cleaning temporary files...
echo.

del /f /s /q "%TEMP%\*" 2>nul
for /d %%D in ("%TEMP%\*") do rd /s /q "%%D" 2>nul

del /f /s /q "C:\Windows\Temp\*" 2>nul
for /d %%D in ("C:\Windows\Temp\*") do rd /s /q "%%D" 2>nul

echo.
echo Temporary file cleanup completed.
echo Some files may remain if they are currently in use.
pause
goto MENU


:DELETE_FIREWALL_RULES
cls
echo.
echo Deleting inbound rules...
netsh advfirewall firewall delete rule dir=in

echo.
echo Deleting outbound rules...
netsh advfirewall firewall delete rule dir=out

powershell.exe -NoProfile -Command "Import-Module NetSecurity; Get-NetFirewallRule -PolicyStore PersistentStore | Remove-NetFirewallRule"

echo.
echo Firewall rule deletion completed.
pause
goto MENU


:FIREWALL_POLICY
cls
echo Applying Windows Firewall profile settings...
echo.

netsh advfirewall set domainprofile state on
netsh advfirewall set domainprofile firewallpolicy BlockInboundAlways,BlockOutbound

netsh advfirewall set privateprofile state on
netsh advfirewall set privateprofile firewallpolicy BlockInboundAlways,BlockOutbound

netsh advfirewall set publicprofile state on
netsh advfirewall set publicprofile firewallpolicy BlockInboundAlways,allowoutbound

netsh advfirewall firewall delete rule dir=in
netsh advfirewall firewall delete rule dir=out

powershell.exe -NoProfile -Command "Import-Module NetSecurity; Get-NetFirewallRule -PolicyStore PersistentStore | Remove-NetFirewallRule"

echo.
echo Firewall settings applied.
pause
goto MENU



:MONITOR_CONNECTIONS
cls
echo Press Ctrl+C to stop monitoring.
echo.
:MONITOR_LOOP
powershell -NoProfile -Command "$p=@{}; Get-Process -ErrorAction SilentlyContinue | ForEach-Object {$p[$_.Id]=$_.ProcessName}; $t=Get-NetTCPConnection -ErrorAction SilentlyContinue | ForEach-Object {[pscustomobject]@{Protocol='TCP';LocalAddress=$_.LocalAddress;LocalPort=$_.LocalPort;RemoteAddress=$_.RemoteAddress;RemotePort=$_.RemotePort;State=$_.State;PID=$_.OwningProcess;Process=$p[[int]$_.OwningProcess]}}; $u=Get-NetUDPEndpoint -ErrorAction SilentlyContinue | ForEach-Object {[pscustomobject]@{Protocol='UDP';LocalAddress=$_.LocalAddress;LocalPort=$_.LocalPort;RemoteAddress='';RemotePort='';State='';PID=$_.OwningProcess;Process=$p[[int]$_.OwningProcess]}}; @($t)+@($u) | Format-Table -AutoSize"
timeout /t 5 /nobreak >nul
cls
goto MONITOR_LOOP



:OPEN_SECPOL
start "" secpol.msc
goto MENU

