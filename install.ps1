# ALSYRON agent installer (Windows) - https://github.com/Mohamad-AlSayed/alsyron-install
#
#   & ([scriptblock]::Create((iwr -UseBasicParsing https://raw.githubusercontent.com/Mohamad-AlSayed/alsyron-install/main/install.ps1).Content)) <install-code>
#
# The agent is downloaded from the ALSYRON platform, and runs ONLY if its SHA-256 is in agents.sha256 here -
# a list kept outside the platform, so a tampered download (or a compromised platform) can't install anything.
# Later updates are checked by the agent itself against the ALSYRON signing key.
param([string]$Code, [string]$Base = 'https://my.alsyron.com')
$ErrorActionPreference = 'Stop'
$List = 'https://raw.githubusercontent.com/Mohamad-AlSayed/alsyron-install/main/agents.sha256'
$id = [Security.Principal.WindowsIdentity]::GetCurrent()
if (-not ([Security.Principal.WindowsPrincipal]$id).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
  throw 'Please run PowerShell as Administrator.'
}
if ($Code -notmatch '^xse_[a-f0-9]{32}$') { throw 'Give the install code from ALSYRON > Add server.' }
if ($Base -notmatch '^https://[A-Za-z0-9.-]+$') { throw 'The platform address must be https://<name>.' }
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
# a folder of its own under Program Files: programs without administrator rights can't swap the file after the check
$dir = Join-Path $env:ProgramFiles ('ALSYRON-setup-' + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $dir | Out-Null
$f = Join-Path $dir 'alsyron-agent.exe'
try {
  Write-Host 'Downloading ALSYRON agent...'
  Invoke-WebRequest -UseBasicParsing "$Base/dl/alsyron-agent-windows-amd64.exe" -OutFile $f
  $sums = (Invoke-WebRequest -UseBasicParsing $List).Content -split "`n"
  $sum = (Get-FileHash -Algorithm SHA256 -LiteralPath $f).Hash.ToLower()
  $hit = $sums | Where-Object { $_ -match "^$sum  alsyron-agent-windows-amd64\.exe( |$)" } | Select-Object -First 1
  if (-not $hit) { throw "STOP: this agent ($sum) is not a signed ALSYRON release. Nothing was installed." }
  Write-Host "Checked: a signed ALSYRON release ($(($hit -split ' ')[3]))."
  & $f enroll $Base $Code
  if ($LASTEXITCODE -ne 0) { throw 'Enrollment failed.' }
  & $f install
} finally {
  Remove-Item -LiteralPath $dir -Recurse -Force -ErrorAction SilentlyContinue
}
Write-Host ''
Write-Host 'Done. This server will appear in ALSYRON in a few seconds.'
