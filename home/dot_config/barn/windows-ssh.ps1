# Run once on a Windows computer whose everyday ssh goes to WSL, to give it a
# second way in: Windows' own ssh server on port 2222, open only to Tailscale
# addresses and only with a key. It starts with Windows, before anyone signs
# in, so it still answers when WSL does not. Running it again is fine. It needs
# an administrator; from the Mac, through WSL (which the login task starts as
# one):
#
#   scp ~/.config/barn/windows-ssh.ps1 <user@address>:/tmp/
#   barn <name> run '/mnt/c/Windows/System32/WindowsPowerShell/v1.0/powershell.exe -ExecutionPolicy Bypass -File "$(wslpath -w /tmp/windows-ssh.ps1)" -Keys "$(wslpath -w ~/.ssh/authorized_keys)"'
#
# -Keys is a file of the public keys that may log in: here the ones WSL accepts.
# Then add `windows = "<user>@<address>:2222"` to the computer in hosts.toml.
param([Parameter(Mandatory)][string]$Keys, [int]$Port = 2222)
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'

$me = [Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()
if (-not $me.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    throw 'run this as an administrator'
}
$lines = @(Get-Content $Keys | Where-Object { $_ -match '^(ssh|ecdsa|sk)-' })
if (-not $lines) { throw "no public key in $Keys" }
$user = $env:USERNAME.ToLower()

$cap = Get-WindowsCapability -Online -Name 'OpenSSH.Server*'
if ($cap.State -ne 'Installed') { Add-WindowsCapability -Online -Name $cap.Name | Out-Null }

# Groups are named by their id below: their names depend on Windows' language
# (so the stock config's "Match Group administrators" would match nothing).
$dir = Join-Path ([Environment]::GetFolderPath('CommonApplicationData')) 'ssh'
if (-not (Test-Path $dir)) {
    New-Item -ItemType Directory $dir | Out-Null
    icacls $dir /inheritance:r /grant '*S-1-5-18:(OI)(CI)F' '*S-1-5-32-544:(OI)(CI)F' '*S-1-5-11:(OI)(CI)RX' | Out-Null
}

# Written before the first start: the stock config would try port 22, which
# belongs to the forward to WSL.
@"
# Windows' own ssh server, the backup way in for when WSL does not answer.
# Everyday ssh is port 22, which Windows forwards to WSL. Written by barn's
# windows-ssh.ps1: change it there and run it again.
Port $Port
AllowUsers $user
PubkeyAuthentication yes
PasswordAuthentication no
KbdInteractiveAuthentication no
AuthorizedKeysFile __PROGRAMDATA__/ssh/administrators_authorized_keys
Subsystem sftp sftp-server.exe
"@ | Set-Content (Join-Path $dir 'sshd_config') -Encoding ascii

# sshd refuses the file when anyone but SYSTEM and the administrators can write it.
$file = Join-Path $dir 'administrators_authorized_keys'
$lines | Set-Content $file -Encoding ascii
icacls $file /inheritance:r /grant '*S-1-5-18:F' '*S-1-5-32-544:F' | Out-Null

if (-not (Test-Path 'HKLM:\SOFTWARE\OpenSSH')) { New-Item 'HKLM:\SOFTWARE\OpenSSH' | Out-Null }
New-ItemProperty 'HKLM:\SOFTWARE\OpenSSH' -Name DefaultShell -PropertyType String -Force `
    -Value "$env:SystemRoot\System32\WindowsPowerShell\v1.0\powershell.exe" | Out-Null

# 100.64.0.0/10 and fd7a:115c:a1e0::/48 are Tailscale's addresses.
Get-NetFirewallRule -Name 'barn-windows-ssh' -ErrorAction SilentlyContinue | Remove-NetFirewallRule
# The rule's name from when barn was called fleet.
Get-NetFirewallRule -Name 'fleet-windows-ssh' -ErrorAction SilentlyContinue | Remove-NetFirewallRule
New-NetFirewallRule -Name 'barn-windows-ssh' -DisplayName 'Windows ssh, the backup way in (Tailscale only)' `
    -Direction Inbound -Action Allow -Protocol TCP -LocalPort $Port `
    -RemoteAddress '100.64.0.0/10', 'fd7a:115c:a1e0::/48' -Profile Any | Out-Null
# The rule the server comes with opens port 22, which is not this server's.
Disable-NetFirewallRule -Name 'OpenSSH-Server-In-TCP' -ErrorAction SilentlyContinue

# Starts with Windows, and again by itself when it stops unexpectedly.
Set-Service sshd -StartupType Automatic
sc.exe failure sshd reset= 86400 actions= restart/5000/restart/5000/restart/60000 | Out-Null
Restart-Service sshd
Start-Sleep 2
if (-not (Get-NetTCPConnection -LocalPort $Port -State Listen -ErrorAction SilentlyContinue)) {
    throw "sshd does not listen on port ${Port}: see $dir\logs\sshd.log"
}
"Windows ssh answers on port $Port for $user, with $($lines.Count) key(s), from Tailscale addresses only"
