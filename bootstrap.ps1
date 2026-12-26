<#
.SYNOPSIS
    Bootstrap Windows dotfiles: create directory junctions from $env:USERPROFILE
    into the windows/ folder of this dotfiles repo.

.DESCRIPTION
    For each config under windows/.config, the script creates a Windows directory
    junction at the corresponding path under $env:USERPROFILE. Junctions behave
    like the original directory to all programs but require no admin rights.

    If a real directory already exists at the target, it is moved aside to
    "<name>.bak-<timestamp>" before the junction is created.

.PARAMETER DotfilesDir
    Path to the dotfiles repo. Defaults to $env:USERPROFILE\dotfiles.

.EXAMPLE
    .\bootstrap.ps1
    .\bootstrap.ps1 -DotfilesDir D:\code\dotfiles
#>

param(
    [string]$DotfilesDir = (Join-Path $env:USERPROFILE 'dotfiles')
)

$ErrorActionPreference = 'Stop'

function Write-Step($msg) { Write-Host "==> $msg" -ForegroundColor Cyan }
function Write-Ok($msg)   { Write-Host "  [ok] $msg" -ForegroundColor Green }
function Write-Warn($msg) { Write-Host "  [warn] $msg" -ForegroundColor Yellow }
function Write-Skip($msg) { Write-Host "  [skip] $msg" -ForegroundColor DarkGray }

if (-not (Test-Path -LiteralPath $DotfilesDir)) {
    throw "Dotfiles repo not found at: $DotfilesDir"
}
$windowsDir = Join-Path $DotfilesDir 'windows'
if (-not (Test-Path -LiteralPath $windowsDir)) {
    throw "windows/ folder not found at: $windowsDir"
}

$configRoot = Join-Path $windowsDir '.config'
if (-not (Test-Path -LiteralPath $configRoot)) {
    throw "Expected .config folder at: $configRoot"
}

$userConfig = Join-Path $env:USERPROFILE '.config'
if (-not (Test-Path -LiteralPath $userConfig)) {
    Write-Step "Creating $userConfig"
    New-Item -ItemType Directory -Path $userConfig | Out-Null
}

# Map of source (relative to repo) -> target (relative to $env:USERPROFILE)
$links = @{
    '.config\opencode'    = '.config\opencode'
    '.config\wezterm'     = '.config\wezterm'
    '.config\yasb'        = '.config\yasb'
    '.t3\userdata\themes' = '.t3\userdata\themes'
}

$stamp = Get-Date -Format 'yyyyMMdd-HHmmss'

foreach ($entry in $links.GetEnumerator()) {
    $sourceRel = $entry.Key
    $targetRel = $entry.Value

    $source = Join-Path $windowsDir $sourceRel
    $target = Join-Path $env:USERPROFILE $targetRel

    if (-not (Test-Path -LiteralPath $source)) {
        Write-Warn "Source missing, skipping: $source"
        continue
    }

    if (Test-Path -LiteralPath $target) {
        $item = Get-Item -LiteralPath $target -Force
        if ($item.LinkType -eq 'Junction') {
            $existingTarget = (Get-Item -LiteralPath $target -Force).Target
            if ($existingTarget -eq $source) {
                Write-Skip "Already linked: $target -> $source"
                continue
            } else {
                Write-Warn "Junction exists but points elsewhere; removing: $target -> $existingTarget"
                Remove-Item -LiteralPath $target -Force
            }
        } else {
            $backup = "$target.bak-$stamp"
            Write-Warn "Existing real path; backing up to $backup"
            # Mirror to backup then remove source. Robocopy handles read-only
            # files (e.g. the read-only .git/HEAD inside git submodules) that
            # PowerShell's Move-Item refuses to touch.
            & robocopy "$target" "$backup" /MIR /R:1 /W:1 /NFL /NDL /NJH /NJS /NC /NS /NP | Out-Null
            if ($LASTEXITCODE -ge 8) {
                throw "robocopy failed backing up $target (exit $LASTEXITCODE)"
            }
            Remove-Item -LiteralPath $target -Recurse -Force
        }
    }

    $targetParent = [System.IO.Path]::GetDirectoryName($target)
    if (-not (Test-Path -LiteralPath $targetParent)) {
        New-Item -ItemType Directory -Path $targetParent -Force | Out-Null
    }

    Write-Step "Linking $target -> $source"
    New-Item -ItemType Junction -Path $target -Target $source | Out-Null
    Write-Ok "Linked $target"
}

# --- PowerShell profiles (copied/hardlinked into $PROFILE's folder, OneDrive-safe) ---
$psSrcDir = Join-Path $windowsDir 'WindowsPowerShell'
if (Test-Path -LiteralPath $psSrcDir) {
    $psDstDir = Split-Path -Parent $PROFILE
    if (-not (Test-Path -LiteralPath $psDstDir)) {
        New-Item -ItemType Directory -Path $psDstDir -Force | Out-Null
    }
    Write-Step "Syncing PowerShell profiles -> $psDstDir"
    foreach ($name in @('profile.ps1', 'Microsoft.PowerShell_profile.ps1')) {
        $src = Join-Path $psSrcDir $name
        $dst = Join-Path $psDstDir $name
        if (-not (Test-Path -LiteralPath $src)) { continue }
        if (Test-Path -LiteralPath $dst) {
            $same = (Get-FileHash $src -Algorithm SHA256).Hash -eq (Get-FileHash $dst -Algorithm SHA256).Hash
            if ($same) {
                Write-Skip "Already up to date: $dst"
                continue
            }
            Copy-Item -LiteralPath $dst -Destination "$dst.bak-$stamp" -Force
            Write-Warn "Backed up existing $name to $name.bak-$stamp"
        }
        Copy-Item -LiteralPath $src -Destination $dst -Force
        Write-Ok "Installed $dst"
    }
}

# --- Mono Font: OpenMono Nerd (https://openmono.com) ---
Write-Step "OpenMono Nerd font"
$userFontsDir = Join-Path $env:LOCALAPPDATA 'Microsoft\Windows\Fonts'
if (Test-Path -LiteralPath (Join-Path $userFontsDir 'OpenMonoNerd-Regular.ttf')) {
    Write-Skip "OpenMono Nerd already installed"
} else {
    $rel = Invoke-RestMethod -Uri 'https://api.github.com/repos/anomalyco/openmono/releases/latest' -Headers @{ 'User-Agent' = 'dotfiles-bootstrap' }
    $asset = $rel.assets | Where-Object { $_.name -match '^OpenMonoNerd-.*\.zip$' } | Select-Object -First 1
    if (-not $asset) { throw "Could not find OpenMonoNerd zip asset in latest release ($($rel.tag_name))" }
    $fontTmp = Join-Path $env:TEMP "openmono-$stamp"
    $fontZip = Join-Path $fontTmp $asset.name
    $fontOut = Join-Path $fontTmp 'extracted'
    New-Item -ItemType Directory -Path $fontOut -Force | Out-Null
    Invoke-WebRequest -Uri $asset.browser_download_url -OutFile $fontZip -UseBasicParsing
    Expand-Archive -Path $fontZip -DestinationPath $fontOut -Force
    New-Item -ItemType Directory -Path $userFontsDir -Force | Out-Null
    $fontsReg = 'HKCU:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Fonts'
    if (-not (Test-Path $fontsReg)) { New-Item -Path $fontsReg -Force | Out-Null }
    foreach ($f in (Get-ChildItem $fontOut -Recurse -File | Where-Object { $_.Extension -in @('.ttf', '.otf') })) {
        $dst = Join-Path $userFontsDir $f.Name
        Copy-Item -LiteralPath $f.FullName -Destination $dst -Force
        $regName = [System.IO.Path]::GetFileNameWithoutExtension($f.Name) + ' (TrueType)'
        Set-ItemProperty -Path $fontsReg -Name $regName -Value $dst
    }
    Remove-Item -LiteralPath $fontTmp -Recurse -Force -ErrorAction SilentlyContinue
    Write-Ok "Installed OpenMono Nerd ($($rel.tag_name)) into $userFontsDir"
}

# --- Status bar: BloodSB + THide (hides the Windows taskbar BloodSB replaces) ---
Write-Step "Status bar apps"
$bloodsb = Join-Path $env:LOCALAPPDATA 'Programs\bloodsb'
if (Test-Path -LiteralPath (Join-Path $bloodsb 'BloodSB.exe')) {
    Write-Skip "BloodSB already installed"
} else {
    # BloodSB has no releases yet, and GitHub only gives CI builds to signed-in users.
    $repo = 'SergioJuniorCE/BloodSB'
    $tmp = Join-Path $env:TEMP "bloodsb-$stamp"
    $run = $null
    if (Get-Command gh -ErrorAction SilentlyContinue) {
        $run = gh run list -R $repo -w blood.yaml -b blood-rewrite -s success -L 1 --json databaseId --jq '.[0].databaseId'
        if ($run) { gh run download $run -R $repo -n yasb-qt-windows-x64 -D $tmp }
    }
    if ($run -and $LASTEXITCODE -eq 0 -and (Test-Path -LiteralPath (Join-Path $tmp 'BloodSB.exe'))) {
        New-Item -ItemType Directory -Path $bloodsb -Force | Out-Null
        Copy-Item -Path (Join-Path $tmp '*') -Destination $bloodsb -Recurse -Force
        Remove-Item -LiteralPath $tmp -Recurse -Force
        & (Join-Path $bloodsb 'yasbc.exe') enable-autostart
        Start-Process (Join-Path $bloodsb 'BloodSB.exe') -WorkingDirectory $bloodsb
        Write-Ok "BloodSB installed in $bloodsb"
    } else {
        Write-Warn "BloodSB not installed. Install GitHub CLI, run 'gh auth login', then run this script again."
    }
}

$thide = 'C:\Program Files\thide\bin\thide.exe'
if (Test-Path -LiteralPath $thide) {
    Write-Skip "THide already installed"
} else {
    # THide isn't on winget; fetch the release MSI and verify it against the release checksums.
    $ver  = '0.1.3'
    $base = "https://github.com/amnweb/thide/releases/download/v$ver"
    $msiName = "thide-$ver-x64.msi"
    $tmp  = Join-Path $env:TEMP "thide-$stamp"
    New-Item -ItemType Directory -Path $tmp -Force | Out-Null
    $msi  = Join-Path $tmp $msiName
    Invoke-WebRequest "$base/$msiName" -OutFile $msi -UseBasicParsing
    # GitHub serves checksums.txt as octet-stream, so save it rather than reading .Content
    Invoke-WebRequest "$base/checksums.txt" -OutFile (Join-Path $tmp 'checksums.txt') -UseBasicParsing
    $expected = (Get-Content (Join-Path $tmp 'checksums.txt') |
        Where-Object { $_ -match [regex]::Escape($msiName) } | Select-Object -First 1) -replace '\s.*$', ''
    $actual = (Get-FileHash $msi -Algorithm SHA256).Hash
    if (-not $expected -or $actual -ne $expected.ToUpper()) {
        throw "THide checksum mismatch (expected '$expected', got '$actual')"
    }
    Write-Step "Installing THide $ver (approve the UAC prompt)"
    $p = Start-Process msiexec.exe -ArgumentList "/i `"$msi`" /qn" -Verb RunAs -Wait -PassThru
    if ($p.ExitCode -ne 0) { throw "THide install failed (msiexec exit $($p.ExitCode))" }
    Remove-Item -LiteralPath $tmp -Recurse -Force
}
& $thide enable-autostart
& $thide start
Write-Ok "THide running and set to start with Windows"

# --- Hotkeys (AutoHotkey) + screenshots (Redhanded on Win+Shift+S via hotkeys.ahk) ---
Write-Step "AutoHotkey + Redhanded"
if (Test-Path -LiteralPath 'C:\Program Files\AutoHotkey\v2\AutoHotkey64.exe') {
    Write-Skip "AutoHotkey already installed"
} else {
    winget install --id AutoHotkey.AutoHotkey -e --silent --accept-source-agreements --accept-package-agreements
}

$redhanded = Join-Path $env:LOCALAPPDATA 'Programs\Redhanded\Redhanded.exe'
if (Test-Path -LiteralPath $redhanded) {
    Write-Skip "Redhanded already installed"
} else {
    $rel = Invoke-RestMethod -Uri 'https://api.github.com/repos/SergioJuniorCE/Redhanded/releases/latest' -Headers @{ 'User-Agent' = 'dotfiles-bootstrap' }
    $asset = $rel.assets | Where-Object { $_.name -eq 'Redhanded.exe' } | Select-Object -First 1
    if (-not $asset) { throw "Could not find Redhanded.exe in latest release ($($rel.tag_name))" }
    New-Item -ItemType Directory -Path (Split-Path $redhanded) -Force | Out-Null
    $download = "$redhanded.download"
    Invoke-WebRequest -Uri $asset.browser_download_url -OutFile $download -UseBasicParsing
    if ("sha256:$((Get-FileHash $download -Algorithm SHA256).Hash)" -ne $asset.digest) {
        Remove-Item -LiteralPath $download -Force
        throw "Redhanded checksum mismatch (expected '$($asset.digest)')"
    }
    Move-Item -LiteralPath $download -Destination $redhanded
    Write-Ok "Installed Redhanded ($($rel.tag_name))"
}

$ahkScript = Join-Path $windowsDir 'AutoHotkey\hotkeys.ahk'
$lnkPath = Join-Path ([Environment]::GetFolderPath('Startup')) 'hotkeys.ahk - Shortcut.lnk'
$lnk = (New-Object -ComObject WScript.Shell).CreateShortcut($lnkPath)
$lnk.TargetPath = $ahkScript
$lnk.WorkingDirectory = Split-Path $ahkScript
$lnk.Save()
Write-Ok "hotkeys.ahk starts with Windows from $ahkScript"

Write-Host ""
Write-Host "Bootstrap complete." -ForegroundColor Green
Write-Host "Open a new terminal or run 'wezterm' to verify."
