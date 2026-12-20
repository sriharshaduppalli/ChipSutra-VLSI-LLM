# Shared settings and helpers for the PowerShell scripts. Dot-source it:
#   . (Join-Path $PSScriptRoot 'common.ps1')
#   $Cfg = Get-VlsiConfig
#
# Settings come from toolchain.env at the repo root; an environment variable with the
# same name wins. Model tags come from modelfiles\Modelfile.<tag>, and each tag's
# base model is that file's FROM line, so adding a size needs no script edit.

$script:VlsiRoot = Split-Path -Parent $PSScriptRoot

function Get-VlsiConfig {
    $root = $script:VlsiRoot
    $vals = @{}
    foreach ($line in Get-Content (Join-Path $root 'toolchain.env')) {
        $line = $line.Trim()
        if (-not $line -or $line.StartsWith('#')) { continue }
        $key, $value = $line -split '=', 2
        $override = [Environment]::GetEnvironmentVariable($key)
        $vals[$key] = if ($override) { $override } else { $value }
    }
    $modelfiles = if ($env:CHIPSUTRA_VLSI_MODELFILES) { $env:CHIPSUTRA_VLSI_MODELFILES } else { Join-Path $root 'modelfiles' }
    $tags = @(Get-ChildItem -Path $modelfiles -Filter 'Modelfile.*' -File |
        Where-Object { $_.Name -notlike '*.example' } |
        ForEach-Object { $_.Name.Substring('Modelfile.'.Length) } | Sort-Object)
    $ollamaDir = if ($env:OLLAMA_WINDOWS_DIR) { $env:OLLAMA_WINDOWS_DIR }
                 elseif ($env:LOCALAPPDATA) { Join-Path $env:LOCALAPPDATA 'Programs\Ollama' }
                 else { '' }
    [pscustomobject]@{
        Root              = $root
        Version           = (Get-Content (Join-Path $root 'VERSION') -Raw).Trim()
        Modelfiles        = $modelfiles
        Tags              = $tags
        ModelName         = $vals['CHIPSUTRA_VLSI_MODEL']
        DefaultTag        = $vals['CHIPSUTRA_VLSI_DEFAULT_TAG']
        DefaultModel      = "$($vals['CHIPSUTRA_VLSI_MODEL']):$($vals['CHIPSUTRA_VLSI_DEFAULT_TAG'])"
        OllamaUrl         = $vals['OLLAMA_URL']
        OllamaDownloadUrl = $vals['OLLAMA_DOWNLOAD_URL']
        OllamaWingetId    = $vals['OLLAMA_WINGET_ID']
        OllamaDir         = $ollamaDir
    }
}

# Tag, model name, Modelfile path and base model, after checking the Modelfile header.
function Get-VlsiTag($Cfg, [string]$Tag) {
    $file = Join-Path $Cfg.Modelfiles "Modelfile.$Tag"
    if (-not (Test-Path $file)) {
        throw "No Modelfile for tag '$Tag'. Available: $($Cfg.Tags -join ', ')"
    }
    $lines = Get-Content $file
    if (-not $lines[0].Contains("v$($Cfg.Version) ")) {
        throw "$file header does not match VERSION=$($Cfg.Version)"
    }
    $from = $lines | Where-Object { $_ -match '^FROM\s+' } | Select-Object -First 1
    if (-not $from) { throw "$file has no FROM line" }
    [pscustomobject]@{
        Tag       = $Tag
        Model     = "$($Cfg.ModelName):$Tag"
        Modelfile = $file
        Base      = ($from -replace '^FROM\s+', '').Trim()
    }
}

# A fresh Windows install is not on this session's PATH until the PATH is re-read.
function Update-SessionPath($Cfg) {
    if ($env:OS -ne 'Windows_NT') { return }
    $machine = [Environment]::GetEnvironmentVariable('Path', 'Machine')
    $user = [Environment]::GetEnvironmentVariable('Path', 'User')
    $env:Path = "$env:Path;$machine;$user"
    if ($Cfg.OllamaDir -and (Test-Path $Cfg.OllamaDir)) { $env:Path = "$env:Path;$($Cfg.OllamaDir)" }
}

function Get-OllamaExe($Cfg) {
    $cmd = Get-Command ollama -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
    if (-not $cmd) {
        Update-SessionPath $Cfg
        $cmd = Get-Command ollama -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
    }
    if ($cmd) { return $cmd.Source }
    return $null
}

function Invoke-Ollama($Cfg, [string[]]$OllamaArgs) {
    $exe = Get-OllamaExe $Cfg
    if (-not $exe) { throw "ollama not found. Install it from $($Cfg.OllamaDownloadUrl), then open a NEW PowerShell window." }
    & $exe @OllamaArgs
    if ($LASTEXITCODE -ne 0) { throw "ollama failed: $OllamaArgs" }
}

function New-VlsiModel($Cfg, $Spec) {
    Write-Host "pull $($Spec.Base) ..."
    Invoke-Ollama $Cfg @('pull', $Spec.Base)
    Write-Host "create $($Spec.Model) ..."
    Invoke-Ollama $Cfg @('create', $Spec.Model, '-f', $Spec.Modelfile)
}
