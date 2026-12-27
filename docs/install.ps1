<#
.SYNOPSIS
  RIDE (Researchers IDE) Interactive Installer, Updater, Repair & Uninstaller for Windows.

.USAGE
  # Automatic zero-click install / update (Command Prompt or PowerShell, non-admin works):
  powershell -NoProfile -ExecutionPolicy Bypass -Command "irm https://kamranmuazzam.github.io/Researchers-IDE-RIDE/install.ps1 | iex"

  # PowerShell shorthand:
  irm https://kamranmuazzam.github.io/Researchers-IDE-RIDE/install.ps1 | iex

  # Optional actions (repair / uninstall / interactive menu / status):
  $env:RIDE_ACTION = 'repair'; irm https://kamranmuazzam.github.io/Researchers-IDE-RIDE/install.ps1 | iex
  $env:RIDE_ACTION = 'menu'; irm https://kamranmuazzam.github.io/Researchers-IDE-RIDE/install.ps1 | iex

  # Local file execution:
  .\scripts\install.ps1 -Action auto|install|update|repair|uninstall|status|menu [-Yes] [-NoLaunch] [-PurgeData]
#>
param(
  [ValidateSet('auto', 'menu', 'install', 'update', 'repair', 'uninstall', 'status')]
  [string]$Action = $(if ($env:RIDE_ACTION) { $env:RIDE_ACTION } else { 'auto' }),
  [switch]$Yes,
  [switch]$NoLaunch,
  [switch]$PurgeData
)

$ErrorActionPreference = 'Stop'
try {
  [Console]::OutputEncoding = [System.Text.UTF8Encoding]::new($false)
} catch {}
try {
  [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
} catch {}

$ManifestUrl = 'https://kamranmuazzam.github.io/Researchers-IDE-RIDE/latest.json'
$FallbackExeUrl = 'https://github.com/kamranmuazzam/Researchers-IDE-RIDE/releases/latest/download/RIDE_x64-setup.exe'
$FillChar = [string][char]0x2588
$EmptyChar = [string][char]0x2591
$TopBlock = [string][char]0x2580
$BotBlock = [string][char]0x2584
$script:LogoShown = $false

$script:BigFont = @{
  'A' = @(' ## ', '#  #', '####', '#  #', '#  #', '    ')
  'D' = @('### ', '#  #', '#  #', '#  #', '### ', '    ')
  'E' = @('####', '#   ', '### ', '#   ', '####', '    ')
  'G' = @(' ###', '#   ', '# ##', '#  #', ' ###', '    ')
  'I' = @('###',  ' # ',  ' # ',  ' # ',  '###',  '   ')
  'L' = @('#  ',  '#  ',  '#  ',  '#  ',  '###',  '   ')
  'N' = @('#  #', '## #', '# ##', '#  #', '#  #', '    ')
  'O' = @(' ## ', '#  #', '#  #', '#  #', ' ## ', '    ')
  'P' = @('### ', '#  #', '### ', '#   ', '#   ', '    ')
  'R' = @('### ', '#  #', '### ', '# # ', '#  #', '    ')
  'S' = @(' ###', '#   ', ' ## ', '   #', '### ', '    ')
  'T' = @('###',  ' # ',  ' # ',  ' # ',  ' # ',  '   ')
  'U' = @('#  #', '#  #', '#  #', '#  #', ' ## ', '    ')
  '!' = @('#',    '#',    '#',    ' ',    '#',    ' ')
  ' ' = @('  ',   '  ',   '  ',   '  ',   '  ',   '  ')
}

function Show-RideLogo {
  if ($script:LogoShown) { return }
  $script:LogoShown = $true
  $tpl = @(
    '######\  ##\ ######\  #######\'
    '##+==##\ ##| ##+==##\ ##+====]'
    '######+] ##| ##|  ##| #####\  '
    '##+==##\ ##| ##|  ##| ##+==]  '
    '##|  ##| ##| ######+] #######\'
    '/=]  /=] /=] /=====]  /======]'
  )
  $map = @{
    '#' = $FillChar
    '+' = [string][char]0x2554
    '=' = [string][char]0x2550
    '\' = [string][char]0x2557
    '|' = [string][char]0x2551
    '/' = [string][char]0x255A
    ']' = [string][char]0x255D
  }
  Write-Host ''
  foreach ($raw in $tpl) {
    $sb = New-Object System.Text.StringBuilder '  '
    foreach ($ch in $raw.ToCharArray()) {
      $k = [string]$ch
      if ($map.ContainsKey($k)) { [void]$sb.Append($map[$k]) } else { [void]$sb.Append($k) }
    }
    Write-Host $sb.ToString() -ForegroundColor Cyan
  }
  Write-Host '  Researchers IDE  -  Windows Installer & Maintenance' -ForegroundColor DarkGray
  Write-Host ''
}

function Show-BigBanner([string]$Text, [string]$Color = 'Cyan') {
  $rows = @('', '', '', '', '', '')
  foreach ($ch in $Text.ToUpperInvariant().ToCharArray()) {
    $k = [string]$ch
    $g = if ($script:BigFont.ContainsKey($k)) { $script:BigFont[$k] } else { $script:BigFont[' '] }
    for ($r = 0; $r -lt 6; $r++) {
      $rows[$r] += ($g[$r] + ' ')
    }
  }
  Write-Host ''
  foreach ($topIdx in @(0, 2, 4)) {
    $r1 = $rows[$topIdx]
    $r2 = $rows[$topIdx + 1]
    $sb = New-Object System.Text.StringBuilder '  '
    for ($c = 0; $c -lt $r1.Length; $c++) {
      $a = $r1[$c] -eq '#'
      $b = $r2[$c] -eq '#'
      if ($a -and $b) { [void]$sb.Append($FillChar) }
      elseif ($a)      { [void]$sb.Append($TopBlock) }
      elseif ($b)      { [void]$sb.Append($BotBlock) }
      else             { [void]$sb.Append(' ') }
    }
    Write-Host $sb.ToString() -ForegroundColor $Color
  }
  Write-Host ''
}

function Test-IsAdmin {
  $id = [Security.Principal.WindowsIdentity]::GetCurrent()
  $principal = New-Object Security.Principal.WindowsPrincipal($id)
  return $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}

function Write-Info([string]$Msg) { Write-Host "  [*] $Msg" -ForegroundColor Cyan }
function Write-Ok([string]$Msg)   { Write-Host "  [+] $Msg" -ForegroundColor Green }
function Write-Warn([string]$Msg) { Write-Host "  [!] $Msg" -ForegroundColor Yellow }
function Write-Err([string]$Msg)  { Write-Host "  [x] $Msg" -ForegroundColor Red }

function Show-InlineBar([int]$Percent, [string]$Label, [bool]$Final = $false) {
  $pct = [Math]::Max(0, [Math]::Min(100, $Percent))
  $width = 26
  $filled = [int][Math]::Round(($pct / 100.0) * $width)
  $empty = $width - $filled
  $bar = ($FillChar * $filled) + ($EmptyChar * $empty)
  $line = "  [$bar] {0,3}%  $Label" -f $pct
  $pad = [Math]::Max(0, 78 - $line.Length)
  if ($Final) {
    Write-Host ("`r$line" + (' ' * $pad)) -ForegroundColor Green
  } else {
    Write-Host ("`r$line" + (' ' * $pad)) -NoNewline -ForegroundColor Cyan
  }
}

function Clean-PathString([string]$Raw) {
  if ([string]::IsNullOrWhiteSpace($Raw)) { return '' }
  return $Raw.Trim().Trim('"').Trim("'").Trim()
}

function Test-SafePath([string]$PathStr) {
  $clean = Clean-PathString $PathStr
  if (-not $clean) { return $false }
  try {
    return (Test-Path -LiteralPath $clean -ErrorAction SilentlyContinue)
  } catch {
    return $false
  }
}

function Extract-ExeFromCommand([string]$Raw) {
  if ([string]::IsNullOrWhiteSpace($Raw)) { return '' }
  $t = $Raw.Trim()
  $candidate = ''
  if ($t.StartsWith('"')) {
    $parts = $t.Substring(1) -split '"', 2
    $candidate = $parts[0]
  } elseif ($t.StartsWith("'")) {
    $parts = $t.Substring(1) -split "'", 2
    $candidate = $parts[0]
  } else {
    $idx = $t.ToLowerInvariant().IndexOf('.exe')
    if ($idx -ge 0) {
      $candidate = $t.Substring(0, $idx + 4)
    } else {
      $candidate = ($t -split '\s+/', 2)[0]
    }
  }
  return (Clean-PathString $candidate)
}

function Get-RideManifest {
  try {
    return Invoke-RestMethod -Uri $ManifestUrl -TimeoutSec 15 -UseBasicParsing
  } catch {
    return $null
  }
}

function Get-InstalledRidePaths {
  $candidates = New-Object System.Collections.Generic.List[string]
  foreach ($base in @($env:LOCALAPPDATA, "$env:LOCALAPPDATA\Programs", $env:ProgramFiles, ${env:ProgramFiles(x86)})) {
    $cleanBase = Clean-PathString $base
    if ($cleanBase) {
      $exe = Join-Path $cleanBase 'RIDE\ride.exe'
      if (Test-SafePath $exe) { $candidates.Add($exe) }
    }
  }
  $roots = @(
    'HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\*',
    'HKLM:\Software\Microsoft\Windows\CurrentVersion\Uninstall\*',
    'HKLM:\Software\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*'
  )
  Get-ItemProperty $roots -ErrorAction SilentlyContinue |
    Where-Object { $_.DisplayName -match '^(RIDE|Researchers IDE)' -or $_.PSChildName -eq 'com.ride.researchers-ide' } |
    ForEach-Object {
      $loc = Clean-PathString ([string]$_.InstallLocation)
      if ($loc) {
        $exe = Join-Path $loc 'ride.exe'
        if (Test-SafePath $exe) { $candidates.Add($exe) }
      }
      $displayIcon = Extract-ExeFromCommand ([string]$_.DisplayIcon)
      if ($displayIcon -and (Split-Path -Leaf $displayIcon) -ieq 'ride.exe' -and (Test-SafePath $displayIcon)) {
        $candidates.Add($displayIcon)
      }
    }
  return $candidates | Select-Object -Unique
}

function Get-RideUninstallers {
  $list = New-Object System.Collections.Generic.List[string]
  $roots = @(
    'HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\*',
    'HKLM:\Software\Microsoft\Windows\CurrentVersion\Uninstall\*',
    'HKLM:\Software\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*'
  )
  Get-ItemProperty $roots -ErrorAction SilentlyContinue |
    Where-Object { $_.DisplayName -match '^(RIDE|Researchers IDE)' -or $_.PSChildName -eq 'com.ride.researchers-ide' } |
    ForEach-Object {
      $raw = @($_.QuietUninstallString, $_.UninstallString) | Where-Object { -not [string]::IsNullOrWhiteSpace([string]$_) } | Select-Object -First 1
      if ($raw) {
        $exe = Extract-ExeFromCommand ([string]$raw)
        if ($exe -and $exe -notmatch '(?i)\\msiexec\.exe$' -and (Test-SafePath $exe)) {
          $list.Add($exe)
        }
      }
    }
  foreach ($base in @($env:LOCALAPPDATA, "$env:LOCALAPPDATA\Programs", $env:ProgramFiles, ${env:ProgramFiles(x86)})) {
    $cleanBase = Clean-PathString $base
    if ($cleanBase) {
      $u = Join-Path $cleanBase 'RIDE\uninstall.exe'
      if (Test-SafePath $u) { $list.Add($u) }
    }
  }
  return $list | Select-Object -Unique
}

function Stop-RideProcesses {
  $running = @(Get-Process -ErrorAction SilentlyContinue | Where-Object { $_.ProcessName -match '^(ride|RIDE.*setup)$' })
  if ($running.Count -eq 0) {
    return
  }
  Write-Info "Closing $($running.Count) running RIDE process(es)..."
  $prevPref = $ErrorActionPreference
  $ErrorActionPreference = 'SilentlyContinue'
  try {
    foreach ($p in $running) {
      Stop-Process -Id $p.Id -Force -ErrorAction SilentlyContinue
    }
    if (Get-Process -Name 'ride' -ErrorAction SilentlyContinue) {
      Start-Process -FilePath 'taskkill.exe' -ArgumentList '/F', '/IM', 'ride.exe', '/T' -WindowStyle Hidden -Wait -ErrorAction SilentlyContinue | Out-Null
    }
  } finally {
    $ErrorActionPreference = $prevPref
  }
  Start-Sleep -Milliseconds 900
}

function Uninstall-AllRide([bool]$RemoveUserData) {
  Stop-RideProcesses
  $isAdmin = Test-IsAdmin
  $uninstallers = @(Get-RideUninstallers)
  $removedAny = $false
  $totalSteps = [Math]::Max(1, $uninstallers.Count + 2)
  $step = 0

  foreach ($u in $uninstallers) {
    $step++
    $cleanU = Clean-PathString $u
    if (-not (Test-SafePath $cleanU)) { continue }
    $dir = Split-Path -Parent $cleanU
    Show-InlineBar ([int](($step / $totalSteps) * 100)) "Uninstalling $dir..." $false
    if (($dir -like "$env:ProgramFiles*" -or $dir -like "${env:ProgramFiles(x86)}*") -and -not $isAdmin) {
      Write-Host ''
      Write-Warn "Found machine-wide install at '$dir' - Windows may prompt for Administrator permission."
    }
    try {
      Start-Process -FilePath $cleanU -ArgumentList "/S _?=$dir" -Wait -ErrorAction Stop
      $removedAny = $true
    } catch {
      Write-Host ''
      Write-Warn "Uninstaller returned an error for ${cleanU}: $($_.Exception.Message)"
    }
    if ((Split-Path -Leaf $dir) -match 'RIDE' -and (Test-SafePath $dir)) {
      Remove-Item -LiteralPath $dir -Recurse -Force -ErrorAction SilentlyContinue
    }
  }

  $step++
  Show-InlineBar ([int](($step / $totalSteps) * 100)) 'Cleaning leftover folders & Store packages...' $false

  foreach ($exe in @(Get-InstalledRidePaths)) {
    $cleanExe = Clean-PathString $exe
    if (-not $cleanExe) { continue }
    $dir = Split-Path -Parent $cleanExe
    if ((Split-Path -Leaf $dir) -match 'RIDE' -and (Test-SafePath $dir)) {
      Remove-Item -LiteralPath $dir -Recurse -Force -ErrorAction SilentlyContinue
      $removedAny = $true
    }
  }

  $appx = @(Get-AppxPackage -ErrorAction SilentlyContinue | Where-Object { $_.Name -like '*RIDE*' -or $_.Name -like '*ResearchersIDE*' })
  foreach ($pkg in $appx) {
    Remove-AppxPackage -Package $pkg.PackageFullName -ErrorAction SilentlyContinue
    $removedAny = $true
  }

  if ($RemoveUserData) {
    $rideHome = Join-Path $env:USERPROFILE '.ride'
    if (Test-SafePath $rideHome) {
      Remove-Item -LiteralPath $rideHome -Recurse -Force -ErrorAction SilentlyContinue
    }
  }

  if ($removedAny) {
    Show-InlineBar 100 'Existing RIDE installation(s) removed.' $true
  } else {
    Show-InlineBar 100 'No existing RIDE installation found.' $true
  }
}

function Download-FileWithProgress([string]$Url, [string]$OutFile, [string]$TitleLabel) {
  $partFile = "$OutFile.part"
  if (Test-SafePath $partFile) { Remove-Item -LiteralPath $partFile -Force -ErrorAction SilentlyContinue }
  try {
    $req = [System.Net.HttpWebRequest]::Create($Url)
    $req.Method = 'GET'
    $req.AllowAutoRedirect = $true
    $req.UserAgent = 'RIDE-Installer/1.0'
    $req.Timeout = 30000
    $req.ReadWriteTimeout = 30000
    $resp = $req.GetResponse()
    try {
      $totalBytes = $resp.ContentLength
      $inStream = $resp.GetResponseStream()
      $outStream = [System.IO.File]::Open($partFile, [System.IO.FileMode]::Create, [System.IO.FileAccess]::Write, [System.IO.FileShare]::None)
      try {
        $buf = New-Object byte[] 262144
        $readTotal = [long]0
        $sw = [System.Diagnostics.Stopwatch]::StartNew()
        $lastDraw = 0
        while (($n = $inStream.Read($buf, 0, $buf.Length)) -gt 0) {
          $outStream.Write($buf, 0, $n)
          $readTotal += $n
          $ms = $sw.ElapsedMilliseconds
          if (($ms - $lastDraw) -ge 120) {
            $lastDraw = $ms
            $mbDone = [Math]::Round($readTotal / 1MB, 1)
            $speed = if ($sw.Elapsed.TotalSeconds -gt 0.1) { [Math]::Round(($readTotal / 1MB) / $sw.Elapsed.TotalSeconds, 1) } else { 0 }
            if ($totalBytes -gt 0) {
              $mbTotal = [Math]::Round($totalBytes / 1MB, 1)
              $pct = [int][Math]::Min(99, [Math]::Floor(($readTotal * 100.0) / $totalBytes))
              Show-InlineBar $pct "$TitleLabel  $mbDone / $mbTotal MB  ($speed MB/s)" $false
            } else {
              Show-InlineBar 50 "$TitleLabel  $mbDone MB  ($speed MB/s)" $false
            }
          }
        }
        $mbDone = [Math]::Round($readTotal / 1MB, 1)
        Show-InlineBar 100 "$TitleLabel  $mbDone MB downloaded" $true
      } finally {
        $outStream.Dispose()
        $inStream.Dispose()
      }
    } finally {
      $resp.Dispose()
    }
    if (Test-SafePath $OutFile) { Remove-Item -LiteralPath $OutFile -Force -ErrorAction SilentlyContinue }
    Move-Item -LiteralPath $partFile -Destination $OutFile -Force
  } catch {
    if (Test-SafePath $partFile) { Remove-Item -LiteralPath $partFile -Force -ErrorAction SilentlyContinue }
    Write-Host ''
    Write-Info 'Retrying download with Invoke-WebRequest...'
    Invoke-WebRequest -Uri $Url -OutFile $OutFile -UseBasicParsing
  }
}

function Parse-SemVer([string]$Raw) {
  if ([string]::IsNullOrWhiteSpace($Raw)) { return $null }
  $c = (($Raw.Trim() -replace '^[vV]+', '') -split '[-+]', 2)[0]
  $parts = @($c -split '\.')
  if ($parts.Count -lt 1) { return $null }
  [int]$maj = 0; [int]$min = 0; [int]$pat = 0
  if (-not [int]::TryParse($parts[0], [ref]$maj)) { return $null }
  if ($parts.Count -ge 2) { [void][int]::TryParse($parts[1], [ref]$min) }
  if ($parts.Count -ge 3) { [void][int]::TryParse($parts[2], [ref]$pat) }
  return @($maj, $min, $pat)
}

function Compare-SemVer([string]$A, [string]$B) {
  $va = Parse-SemVer $A
  $vb = Parse-SemVer $B
  if ($null -eq $va -or $null -eq $vb) { return -2 }
  for ($i = 0; $i -lt 3; $i++) {
    if ($va[$i] -lt $vb[$i]) { return -1 }
    if ($va[$i] -gt $vb[$i]) { return 1 }
  }
  return 0
}

function Invoke-AutoRide([bool]$LaunchAfter) {
  Show-RideLogo
  Show-InlineBar 15 'Checking installed version & latest release...' $false
  $manifest = Get-RideManifest
  $latestVer = if ($manifest -and $manifest.version) { Clean-PathString ([string]$manifest.version) } else { '' }
  $paths = @(Get-InstalledRidePaths)
  $installedVer = ''
  if ($paths.Count -gt 0) {
    try {
      $installedVer = ([string](Get-Item -LiteralPath $paths[0]).VersionInfo.ProductVersion).Trim()
    } catch {}
  }

  $doneWord = 'INSTALLED!'
  if ($paths.Count -gt 0 -and $latestVer -and $installedVer) {
    $cmp = Compare-SemVer $installedVer $latestVer
    if ($cmp -ge 0) {
      Show-InlineBar 100 "RIDE v$latestVer is already installed and up to date." $true
      Show-BigBanner 'UP TO DATE!' 'Green'
      Write-Info "Version  : v$installedVer"
      Write-Info "Location : $($paths[0])"
      $running = @(Get-Process -Name 'ride' -ErrorAction SilentlyContinue)
      if ($running.Count -gt 0) {
        Write-Info "RIDE is already running (PID $($running[0].Id))."
      } elseif ($LaunchAfter) {
        Write-Info 'Launching RIDE...'
        Start-Process -FilePath $paths[0]
      }
      Write-Host '  (Optional: set $env:RIDE_ACTION="repair" or "menu" before running for repair/uninstall.)' -ForegroundColor DarkGray
      Write-Host ''
      return
    }
    Show-InlineBar 100 "Updating RIDE ($installedVer -> $latestVer)..." $true
    Show-BigBanner 'UPDATING' 'Cyan'
    $doneWord = 'UPDATED!'
  } elseif ($paths.Count -gt 0 -and -not $latestVer) {
    Show-InlineBar 100 "RIDE $installedVer installed (offline; refreshing latest release...)" $true
    Show-BigBanner 'UPDATING' 'Cyan'
    $doneWord = 'UPDATED!'
  } else {
    $lbl = if ($latestVer) { "v$latestVer" } else { 'latest' }
    Show-InlineBar 100 "Installing RIDE $lbl..." $true
    Show-BigBanner 'INSTALLING' 'Cyan'
  }

  Stop-RideProcesses
  Install-LatestRide -LaunchAfter $LaunchAfter -PrefetchedManifest $manifest -DoneWord $doneWord
}

function Install-LatestRide([bool]$LaunchAfter, $PrefetchedManifest = $null, [string]$DoneWord = 'INSTALLED!') {
  $manifest = if ($null -ne $PrefetchedManifest) { $PrefetchedManifest } else { Get-RideManifest }
  if ($null -eq $PrefetchedManifest) {
    Show-InlineBar 5 'Checking latest release...' $false
  }
  $url = $FallbackExeUrl
  $expectedSha = $null
  $targetVer = 'latest'

  if ($manifest) {
    if ($manifest.version) { $targetVer = $manifest.version }
    if ($manifest.platforms -and $manifest.platforms.windowsX8664) {
      if ($manifest.platforms.windowsX8664.url) { $url = $manifest.platforms.windowsX8664.url }
      if ($manifest.platforms.windowsX8664.sha256) { $expectedSha = $manifest.platforms.windowsX8664.sha256 }
    }
  }
  if ($null -eq $PrefetchedManifest) {
    Show-InlineBar 100 "Target version: RIDE v$targetVer" $true
  }

  $installer = Join-Path $env:TEMP 'RIDE_x64-setup.exe'
  Download-FileWithProgress -Url $url -OutFile $installer -TitleLabel "RIDE v$targetVer"

  if (-not (Test-SafePath $installer) -or (Get-Item -LiteralPath $installer).Length -lt 100000) {
    throw 'Downloaded installer appears incomplete or invalid.'
  }

  if ($expectedSha) {
    Show-InlineBar 50 'Verifying SHA-256 checksum...' $false
    $actualSha = (Get-FileHash -LiteralPath $installer -Algorithm SHA256).Hash.ToLowerInvariant()
    if ($actualSha -ne $expectedSha.ToLowerInvariant()) {
      Write-Host ''
      Remove-Item -LiteralPath $installer -Force -ErrorAction SilentlyContinue
      throw "SHA-256 verification failed (expected $expectedSha, got $actualSha)."
    }
    Show-InlineBar 100 "SHA-256 verified ($($actualSha.Substring(0, 12))...)" $true
  }

  Stop-RideProcesses

  $isAdmin = Test-IsAdmin
  $existing = @(Get-InstalledRidePaths)
  $targetDir = if ($existing.Count -gt 0) {
    Split-Path -Parent $existing[0]
  } elseif ($isAdmin) {
    Join-Path $env:ProgramFiles 'RIDE'
  } else {
    Join-Path $env:LOCALAPPDATA 'RIDE'
  }

  $nsisArgs = @('/S', "/D=$targetDir")
  $needsElevation = (-not $isAdmin) -and ($targetDir -like "$env:ProgramFiles*" -or $targetDir -like "${env:ProgramFiles(x86)}*")
  if ($needsElevation) {
    Write-Info "Requesting administrator permission to update $targetDir..."
    $proc = Start-Process -FilePath $installer -ArgumentList $nsisArgs -Verb RunAs -PassThru
  } else {
    $proc = Start-Process -FilePath $installer -ArgumentList $nsisArgs -PassThru
  }
  $pct = 10
  while (-not $proc.HasExited) {
    $pct = [Math]::Min(90, $pct + 4)
    Show-InlineBar $pct "Installing RIDE v$targetVer into $targetDir..." $false
    Start-Sleep -Milliseconds 300
    $proc.Refresh()
  }
  try { $proc.WaitForExit() } catch {}
  if ($null -ne $proc.ExitCode -and $proc.ExitCode -ne 0) {
    Write-Host ''
    throw "Installer exited with code $($proc.ExitCode)."
  }

  # Wait cleanly up to 15s for NSIS file flush / sub-process completion
  $installed = @()
  for ($i = 0; $i -lt 30; $i++) {
    Show-InlineBar ([Math]::Min(98, 90 + [int]($i / 4))) 'Finalizing RIDE installation...' $false
    $installed = @(Get-InstalledRidePaths)
    if ($installed.Count -gt 0) { break }
    Start-Sleep -Milliseconds 500
  }
  Remove-Item -LiteralPath $installer -Force -ErrorAction SilentlyContinue

  if ($installed.Count -gt 0) {
    $ver = (Get-Item -LiteralPath $installed[0]).VersionInfo.ProductVersion
    Show-InlineBar 100 "RIDE $ver installed at $($installed[0])" $true
    Show-BigBanner $DoneWord 'Green'
    if ($LaunchAfter) {
      Write-Info 'Launching RIDE...'
      Start-Process -FilePath $installed[0]
    }
  } else {
    Write-Host ''
    Write-Warn "Installation finished, but ride.exe was not found in '$targetDir' or standard paths."
  }
}

function Show-RideStatus {
  Write-Host ''
  Write-Host '=== RIDE Status & Diagnostics ===' -ForegroundColor White
  $adminLabel = if (Test-IsAdmin) { 'Yes (Administrator)' } else { 'No (Standard user)' }
  Write-Host "  Admin shell  : $adminLabel"
  $running = @(Get-Process -Name 'ride' -ErrorAction SilentlyContinue)
  $pidLabel = if ($running.Count -gt 0) { ($running.Id -join ', ') } else { 'None' }
  Write-Host "  Running PIDs : $pidLabel"

  $paths = @(Get-InstalledRidePaths)
  if ($paths.Count -eq 0) {
    Write-Host '  Installed    : Not found'
  } else {
    foreach ($p in $paths) {
      $v = (Get-Item -LiteralPath $p).VersionInfo.ProductVersion
      Write-Host "  Installed    : $v ($p)"
    }
  }

  $appx = @(Get-AppxPackage -ErrorAction SilentlyContinue | Where-Object { $_.Name -like '*RIDE*' -or $_.Name -like '*ResearchersIDE*' })
  if ($appx.Count -gt 0) {
    foreach ($pkg in $appx) {
      Write-Host "  Store/MSIX   : $($pkg.Version) ($($pkg.Name))"
    }
  }

  $manifest = Get-RideManifest
  if ($manifest -and $manifest.version) {
    Write-Host "  Latest online: $($manifest.version)"
  } else {
    Write-Host '  Latest online: Unavailable (offline or unreachable)'
  }
  Write-Host ''
}

function Confirm-Choice([string]$Prompt, [bool]$DefaultYes = $false) {
  if ($Yes) { return $true }
  $suffix = if ($DefaultYes) { '[Y/n]' } else { '[y/N]' }
  $ans = Read-Host "$Prompt $suffix"
  if ([string]::IsNullOrWhiteSpace($ans)) { return $DefaultYes }
  return $ans.Trim().ToLowerInvariant().StartsWith('y')
}

function Invoke-RideAction([string]$Chosen, [bool]$Interactive = $false) {
  Show-RideLogo
  switch ($Chosen) {
    'auto' {
      Invoke-AutoRide -LaunchAfter (-not $NoLaunch)
    }
    'install' {
      Show-BigBanner 'INSTALLING' 'Cyan'
      Stop-RideProcesses
      Install-LatestRide -LaunchAfter (-not $NoLaunch) -DoneWord 'INSTALLED!'
    }
    'update' {
      Show-BigBanner 'UPDATING' 'Cyan'
      Stop-RideProcesses
      Install-LatestRide -LaunchAfter (-not $NoLaunch) -DoneWord 'UPDATED!'
    }
    'repair' {
      $wipeData = $PurgeData.IsPresent
      if ($Interactive -and -not $Yes -and -not $PurgeData) {
        $wipeData = Confirm-Choice 'Also reset local ~/.ride cache and saved session?' $false
      }
      Show-BigBanner 'REPAIRING' 'Yellow'
      Uninstall-AllRide -RemoveUserData $wipeData
      Install-LatestRide -LaunchAfter (-not $NoLaunch) -DoneWord 'REPAIRED!'
    }
    'uninstall' {
      $wipeData = $PurgeData.IsPresent
      if ($Interactive -and -not $Yes -and -not $PurgeData) {
        $wipeData = Confirm-Choice 'Also remove local ~/.ride cache and saved session?' $false
      }
      Show-BigBanner 'UNINSTALLING' 'Yellow'
      Uninstall-AllRide -RemoveUserData $wipeData
      Show-BigBanner 'UNINSTALLED!' 'Green'
    }
    'status' {
      Show-RideStatus
    }
  }
}

function Wait-BeforeExit([int]$Seconds = 10, [bool]$Failed = $false) {
  $label = if ($Failed) { 'Setup encountered an error.' } else { 'Finished.' }
  $color = if ($Failed) { 'Yellow' } else { 'DarkGray' }
  $keyPressed = $false
  for ($s = $Seconds; $s -ge 1; $s--) {
    $msg = "  $label Closing in {0,2}s (press any key to close now)...   " -f $s
    Write-Host "`r$msg" -NoNewline -ForegroundColor $color
    for ($tick = 0; $tick -lt 10; $tick++) {
      try {
        if (-not [Console]::IsInputRedirected -and [Console]::KeyAvailable) {
          [void][Console]::ReadKey($true)
          $keyPressed = $true
          break
        }
      } catch {}
      Start-Sleep -Milliseconds 100
    }
    if ($keyPressed) { break }
  }
  Write-Host ("`r  $label                                                     ") -ForegroundColor $color
  Write-Host ''
}

$scriptFailed = $false
$shouldPause = $true

try {
  if ($Action -ne 'menu') {
    Invoke-RideAction $Action $false
  } else {
    Show-RideLogo
    Show-RideStatus

    while ($true) {
      Write-Host '  Choose an action:'
      Write-Host '    [1] Install / Update to latest RIDE'
      Write-Host '    [2] Repair (close, clean uninstall all copies, fresh reinstall)'
      Write-Host '    [3] Uninstall completely'
      Write-Host '    [4] Refresh status'
      Write-Host '    [5] Exit'
      $pick = (Read-Host '  Enter choice (1-5)').Trim()
      switch ($pick) {
        '1' { Invoke-RideAction 'install' $true; break }
        '2' { Invoke-RideAction 'repair' $true; break }
        '3' { Invoke-RideAction 'uninstall' $true; break }
        '4' { Show-RideStatus; continue }
        '5' { $shouldPause = $false; break }
        default { Write-Warn 'Please enter 1, 2, 3, 4, or 5.' }
      }
      if ($pick -in @('1', '2', '3', '5')) { break }
    }
  }
} catch {
  $scriptFailed = $true
  $shouldPause = $true
  Show-BigBanner 'ERROR' 'Red'
  Write-Err $_.Exception.Message
}

if ($shouldPause) {
  Wait-BeforeExit -Seconds 10 -Failed $scriptFailed
}

if ($scriptFailed) {
  [Environment]::ExitCode = 1
}
