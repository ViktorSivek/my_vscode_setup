<#
  Apply the look to VS Code on Windows.
  Merges into your existing settings.json - your other settings are kept.

  Usage:
    powershell -ExecutionPolicy Bypass -File .\scripts\apply.ps1
    powershell -ExecutionPolicy Bypass -File .\scripts\apply.ps1 -DryRun
#>
[CmdletBinding()]
param(
  [switch]$DryRun,
  [string]$UserDir = "$env:APPDATA\Code\User"
)

$ErrorActionPreference = 'Stop'
$Repo = Split-Path -Parent (Split-Path -Parent $MyInvocation.MyCommand.Path)

Write-Host "VS Code user folder: $UserDir"
if (-not (Test-Path $UserDir)) {
  throw "Not found. Is VS Code installed? Pass -UserDir to point at it manually."
}

function Remove-JsonComments([string]$Text) {
  # Strip // and /* */ comments that are not inside strings.
  $sb = [System.Text.StringBuilder]::new()
  $inStr = $false; $esc = $false; $i = 0
  while ($i -lt $Text.Length) {
    $c = $Text[$i]
    if ($inStr) {
      [void]$sb.Append($c)
      if ($esc) { $esc = $false }
      elseif ($c -eq '\') { $esc = $true }
      elseif ($c -eq '"') { $inStr = $false }
      $i++; continue
    }
    if ($c -eq '"') { $inStr = $true; [void]$sb.Append($c); $i++; continue }
    if ($c -eq '/' -and $i + 1 -lt $Text.Length -and $Text[$i+1] -eq '/') {
      while ($i -lt $Text.Length -and $Text[$i] -ne "`n") { $i++ }
      continue
    }
    if ($c -eq '/' -and $i + 1 -lt $Text.Length -and $Text[$i+1] -eq '*') {
      $i += 2
      while ($i + 1 -lt $Text.Length -and -not ($Text[$i] -eq '*' -and $Text[$i+1] -eq '/')) { $i++ }
      $i += 2; continue
    }
    [void]$sb.Append($c); $i++
  }
  # drop trailing commas
  return ($sb.ToString() -replace ',(\s*[}\]])', '$1')
}

function ConvertTo-OrderedHashtable($Obj) {
  if ($Obj -is [System.Management.Automation.PSCustomObject]) {
    $h = [ordered]@{}
    foreach ($p in $Obj.PSObject.Properties) { $h[$p.Name] = ConvertTo-OrderedHashtable $p.Value }
    return $h
  }
  if ($Obj -is [object[]]) { return @($Obj | ForEach-Object { ConvertTo-OrderedHashtable $_ }) }
  return $Obj
}

function Read-JsonFile([string]$Path, $Fallback) {
  if (-not (Test-Path $Path)) { return $Fallback }
  $raw = Get-Content -Raw -Encoding UTF8 $Path
  if ([string]::IsNullOrWhiteSpace($raw)) { return $Fallback }
  try { return ConvertTo-OrderedHashtable (Remove-JsonComments $raw | ConvertFrom-Json) }
  catch { throw "Could not parse $Path : $_`nFix it or move it aside, then re-run." }
}

# ---- settings ----
$settingsPath = Join-Path $UserDir 'settings.json'
$new = Read-JsonFile (Join-Path $Repo 'settings\look.json') ([ordered]@{})
$cur = Read-JsonFile $settingsPath ([ordered]@{})
$hadComments = (Test-Path $settingsPath) -and ((Get-Content -Raw -Encoding UTF8 $settingsPath) -match '//')

$added = 0; $changed = 0
foreach ($k in $new.Keys) {
  if ($k -eq 'workbench.colorCustomizations') {
    if ($cur[$k] -isnot [System.Collections.Specialized.OrderedDictionary]) { $cur[$k] = [ordered]@{} }
    foreach ($ck in $new[$k].Keys) {
      if (-not $cur[$k].Contains($ck)) { $added++ }
      elseif ($cur[$k][$ck] -ne $new[$k][$ck]) { $changed++ }
      $cur[$k][$ck] = $new[$k][$ck]
    }
  } else {
    if (-not $cur.Contains($k)) { $added++ }
    elseif (($cur[$k] | ConvertTo-Json -Compress -Depth 10) -ne ($new[$k] | ConvertTo-Json -Compress -Depth 10)) { $changed++ }
    $cur[$k] = $new[$k]
  }
}
Write-Host "  settings.json: $added added, $changed updated, $($cur.Keys.Count) keys total"
if ($hadComments) {
  Write-Host "  note: comments in your settings.json will not survive the merge (the backup keeps them)"
}

# ---- keybindings ----
$keysPath = Join-Path $UserDir 'keybindings.json'
$newKeys  = @(Read-JsonFile (Join-Path $Repo 'keybindings.json') @())
$curKeys  = @(Read-JsonFile $keysPath @())
$kept = @($curKeys | Where-Object {
  $k = $_
  -not ($newKeys | Where-Object { $_.command -eq $k.command -and $_.key -eq $k.key })
})
$mergedKeys = @($kept + $newKeys)
Write-Host "  keybindings.json: $($newKeys.Count) applied, $($kept.Count) of yours kept"

if ($DryRun) {
  Write-Host "`nDry run - nothing written. Re-run without -DryRun to apply."
  exit 0
}

$stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
foreach ($p in @($settingsPath, $keysPath)) {
  if (Test-Path $p) {
    Copy-Item $p "$p.bak-$stamp"
    Write-Host "  backup: $(Split-Path -Leaf $p).bak-$stamp"
  }
}

($cur        | ConvertTo-Json -Depth 10) | Set-Content -Encoding UTF8 $settingsPath
($mergedKeys | ConvertTo-Json -Depth 10) | Set-Content -Encoding UTF8 $keysPath

Write-Host "`nInstalling the two theme extensions..."
if (Get-Command code -ErrorAction SilentlyContinue) {
  Get-Content (Join-Path $Repo 'extensions.txt') | Where-Object { $_.Trim() } | ForEach-Object {
    code --install-extension $_.Trim() --force
  }
} else {
  Write-Host "  'code' not on PATH. Install these two from the Extensions view:"
  Get-Content (Join-Path $Repo 'extensions.txt') | ForEach-Object { Write-Host "    $_" }
}

Write-Host "`nDone. Reload VS Code:  Ctrl+Shift+P -> 'Developer: Reload Window'"
Write-Host "To undo: restore the .bak-* file next to your settings.json."
