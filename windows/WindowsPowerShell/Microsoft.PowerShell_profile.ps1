# Ultra-fast PowerShell profile (zero external processes, zero module auto-imports)

# Aliases via provider (avoids auto-loading Microsoft.PowerShell.Utility)
${alias:c} = 'cmdc'
${alias:codium} = 'codium-insiders'
${alias:cc} = 'codium'
${alias:h2} = 'Invoke-Local-H2'

function godot {
    & "C:\Users\sergi\OneDrive\Desktop\godot\Godot_v4.6.3-stable_win64.exe" @args
}

function gx {
    param([Parameter(ValueFromRemainingArguments)][string[]]$Message)
    if (-not $Message) {
        Write-Error "Usage: gx <commit message>"
        return
    }
    git add .
    git commit -m ($Message -join ' ')
    git push
}

function Invoke-Local-H2 {
    $npmPrefix = npm prefix -s
    & "$npmPrefix\node_modules\.bin\shopify.ps1" hydrogen @args
}

function fuser {
    param([int]$Port)
    if (-not $Port) {
        Write-Host "Usage: fuser <port>"
        Write-Host "  Kills the process listening on the given TCP port."
        return
    }
    $conns = Get-NetTCPConnection -LocalPort $Port -State Listen -ErrorAction SilentlyContinue
    if (-not $conns) {
        Write-Host "No process listening on port $Port."
        return
    }
    foreach ($conn in ($conns | Sort-Object OwningProcess -Unique)) {
        $proc = Get-Process -Id $conn.OwningProcess -ErrorAction SilentlyContinue
        $name = if ($proc) { $proc.ProcessName } else { "(pid $($conn.OwningProcess))" }
        Write-Host "Killing $name on port $Port..."
        Stop-Process -Id $conn.OwningProcess -Force -ErrorAction SilentlyContinue
    }
    Write-Host "Port $Port is now free."
}

# Precomputed ANSI + Nerd Font segments (pure ASCII source -> immune to PS 5.1 encoding issues)
# Single-line, zero \u200b / \u2800 / right-prompt / OSC escapes -> zero PSReadLine 2.0 printing bugs
$_e = [char]27
$script:__pShell     = "$_e[38;2;0;119;194m" + [char]0xE0B6 + "$_e[48;2;0;119;194;38;2;255;255;255m " + [char]0xF120 + " ps $_e[48;2;255;146;72;38;2;0;119;194m" + [char]0xE0B0 + "$_e[38;2;45;52;54m " + [char]0xF07B + " "
$script:__pPathToGit = " $_e[48;2;255;251;56;38;2;255;146;72m" + [char]0xE0B0 + "$_e[38;2;1;22;39m " + [char]0xE725 + " "
$script:__pPathToTim = " $_e[48;2;131;118;156;38;2;255;146;72m" + [char]0xE0B0 + "$_e[38;2;255;255;255m " + [char]0xEBA2 + " "
$script:__pGitToTim  = " $_e[48;2;131;118;156;38;2;255;251;56m" + [char]0xE0B0 + "$_e[38;2;255;255;255m " + [char]0xEBA2 + " "
$script:__pPathEnd   = " $_e[0m$_e[38;2;255;146;72m" + [char]0xE0B4
$script:__pGitEnd    = " $_e[0m$_e[38;2;255;251;56m" + [char]0xE0B4
$script:__pTimEnd    = " $_e[0m$_e[38;2;131;118;156m" + [char]0xE0B4
$script:__pArrowOk   = "$_e[0m $_e[38;2;33;199;199m" + [char]0x276F + "$_e[0m "
$script:__pArrowErr  = "$_e[0m $_e[38;2;239;83;80m" + [char]0x276F + "$_e[0m "
$script:__pHome      = $HOME.TrimEnd('\')
$script:__pLastDir   = $null
$script:__pHeadFile  = $null
$script:__pLastId    = -1
$script:__pFirst     = $true

function global:prompt {
    $ok = $?
    $exitCode = $global:LASTEXITCODE

    # 1. Current directory label (zero cmdlets)
    $loc = $ExecutionContext.SessionState.Path.CurrentLocation
    $isFS = ($loc.Provider.Name -eq 'FileSystem')
    $dir = if ($isFS) { $loc.ProviderPath } else { $loc.Path }

    if ($dir -eq $script:__pHome) {
        $label = '~'
    } else {
        $idx = $dir.LastIndexOf('\')
        if ($idx -ge 0 -and $idx -lt ($dir.Length - 1)) {
            $label = $dir.Substring($idx + 1)
        } else {
            $label = $dir
        }
    }

    # 2. Git branch via direct .git\HEAD read with per-directory path cache (zero git.exe spawn)
    $branch = $null
    if ($isFS) {
        if ($dir -ne $script:__pLastDir) {
            $script:__pLastDir = $dir
            $script:__pHeadFile = $null
            $cur = $dir
            while ($cur) {
                $gitPath = $cur + '\.git'
                if ([System.IO.Directory]::Exists($gitPath)) {
                    $script:__pHeadFile = $gitPath + '\HEAD'
                    break
                } elseif ([System.IO.File]::Exists($gitPath)) {
                    $line = [System.IO.File]::ReadAllText($gitPath).Trim()
                    if ($line.StartsWith('gitdir:')) {
                        $gd = $line.Substring(7).Trim()
                        if (-not [System.IO.Path]::IsPathRooted($gd)) {
                            $gd = [System.IO.Path]::Combine($cur, $gd)
                        }
                        $script:__pHeadFile = $gd + '\HEAD'
                    }
                    break
                }
                $parent = [System.IO.Path]::GetDirectoryName($cur)
                if ($parent -eq $cur) { break }
                $cur = $parent
            }
        } elseif ($null -eq $script:__pHeadFile -and [System.IO.Directory]::Exists($dir + '\.git')) {
            $script:__pHeadFile = $dir + '\.git\HEAD'
        }

        if ($script:__pHeadFile -and [System.IO.File]::Exists($script:__pHeadFile)) {
            $head = [System.IO.File]::ReadAllText($script:__pHeadFile).Trim()
            if ($head.StartsWith('ref: refs/heads/')) {
                $branch = $head.Substring(16)
            } elseif ($head.Length -ge 7) {
                $branch = $head.Substring(0, 7)
            }
        }
    }

    # 3. Last command execution time (skipped on initial empty prompt)
    $dur = $null
    if ($script:__pFirst) {
        $script:__pFirst = $false
    } else {
        $h = Get-History -Count 1 -ErrorAction Ignore
        if ($h -and $h.Id -ne $script:__pLastId) {
            $script:__pLastId = $h.Id
            $ms = [int]($h.EndExecutionTime - $h.StartExecutionTime).TotalMilliseconds
            if ($ms -ge 60000) {
                $dur = "{0}m {1}s" -f [int]($ms / 60000), [int](($ms % 60000) / 1000)
            } elseif ($ms -ge 1000) {
                $dur = "{0:0.0}s" -f ($ms / 1000.0)
            } else {
                $dur = "${ms}ms"
            }
        }
    }

    # 4. Assemble prompt
    $out = $script:__pShell + $label
    if ($branch) {
        $out += $script:__pPathToGit + $branch
        if ($dur) {
            $out += $script:__pGitToTim + $dur + $script:__pTimEnd
        } else {
            $out += $script:__pGitEnd
        }
    } else {
        if ($dur) {
            $out += $script:__pPathToTim + $dur + $script:__pTimEnd
        } else {
            $out += $script:__pPathEnd
        }
    }

    $global:LASTEXITCODE = $exitCode
    if ($ok) { return $out + $script:__pArrowOk }
    return $out + $script:__pArrowErr
}
