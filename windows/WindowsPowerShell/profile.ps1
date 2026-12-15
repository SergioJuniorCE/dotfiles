
# ASCII BOAT SHELL INTEGRATION START boat
function boat {
  $currentFile = [System.IO.Path]::GetTempFileName()
  $convoFile = [System.IO.Path]::GetTempFileName()
  $oldCurrentFile = [Environment]::GetEnvironmentVariable("BOAT_CURRENT_ID_FILE", "Process")
  $oldConvoFile = [Environment]::GetEnvironmentVariable("BOAT_CURRENT_CONVO_FILE", "Process")
  [Environment]::SetEnvironmentVariable("BOAT_CURRENT_ID_FILE", $currentFile, "Process")
  [Environment]::SetEnvironmentVariable("BOAT_CURRENT_CONVO_FILE", $convoFile, "Process")
  try {
    & "C:\Users\sergi\.ascii\bin\boat.exe" @args
    $status = $LASTEXITCODE
    if ($status -eq 0 -and $args.Count -gt 0 -and @("new", "start", "fork") -contains $args[0] -and (Test-Path $currentFile)) {
      $currentId = (Get-Content -Raw $currentFile -ErrorAction SilentlyContinue | Out-String).Trim()
      if ($currentId) {
        [Environment]::SetEnvironmentVariable("BOAT_CURRENT_ID", $currentId, "Process")
      }
    }
    if ($status -eq 0 -and $args.Count -gt 0 -and $args[0] -eq "prompt" -and (Test-Path $convoFile)) {
      $currentConvo = (Get-Content -Raw $convoFile -ErrorAction SilentlyContinue | Out-String).Trim()
      if ($currentConvo) {
        [Environment]::SetEnvironmentVariable("BOAT_CURRENT_CONVO", $currentConvo, "Process")
      }
    }
  } finally {
    if ($oldCurrentFile) {
      [Environment]::SetEnvironmentVariable("BOAT_CURRENT_ID_FILE", $oldCurrentFile, "Process")
    } else {
      [Environment]::SetEnvironmentVariable("BOAT_CURRENT_ID_FILE", $null, "Process")
    }
    if ($oldConvoFile) {
      [Environment]::SetEnvironmentVariable("BOAT_CURRENT_CONVO_FILE", $oldConvoFile, "Process")
    } else {
      [Environment]::SetEnvironmentVariable("BOAT_CURRENT_CONVO_FILE", $null, "Process")
    }
    Remove-Item -Force $currentFile -ErrorAction SilentlyContinue
    Remove-Item -Force $convoFile -ErrorAction SilentlyContinue
  }
  $global:LASTEXITCODE = $status
  return
}
# ASCII BOAT SHELL INTEGRATION END boat

# Direct alias-provider assignment avoids auto-importing Microsoft.PowerShell.Utility (~70-95ms)
${alias:opencode} = "$HOME\.opencode\native\opencode-native.exe"
