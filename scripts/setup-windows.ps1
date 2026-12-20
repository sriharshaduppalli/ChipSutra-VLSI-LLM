# ChipSutra-VLSI-LLM: ensure Ollama exists, then build model tag(s).
#   .\setup.ps1                          # default tag from toolchain.env
#   .\setup.ps1 -Tag 7b                  # any modelfiles\Modelfile.<tag>, or 'all'
#   .\setup.ps1 -InstallDependencies     # install Ollama with winget first
param(
    [switch]$InstallDependencies,
    [string]$Tag
)

$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'common.ps1')
$Cfg = Get-VlsiConfig
Set-Location $Cfg.Root
if (-not $Tag) { $Tag = $Cfg.DefaultTag }
$tags = if ($Tag -eq 'all') { $Cfg.Tags } else { @($Tag) }
$specs = @($tags | ForEach-Object { Get-VlsiTag $Cfg $_ })

function Ensure-Ollama {
    if (Get-OllamaExe $Cfg) { return $true }
    if (-not $InstallDependencies) {
        Write-Host 'Ollama not found in this terminal.'
        Write-Host 'Fix: close PowerShell, open a NEW window, then run:'
        Write-Host "  cd $($Cfg.Root)"
        Write-Host "  .\setup.ps1 -Tag $Tag"
        Write-Host "Or: .\setup.ps1 -InstallDependencies -Tag $Tag"
        return $false
    }
    if (-not (Get-Command winget -ErrorAction SilentlyContinue)) {
        Write-Host "Install Ollama from $($Cfg.OllamaDownloadUrl)"
        return $false
    }
    Write-Host 'Installing Ollama via winget...'
    & winget install -e --id $Cfg.OllamaWingetId --accept-package-agreements --accept-source-agreements
    if (Get-OllamaExe $Cfg) {
        Write-Host 'Ollama is available in this session.'
        return $true
    }
    Write-Host ''
    Write-Host 'Ollama installed. Start the Ollama app from the Start menu, then open a NEW PowerShell and run:'
    Write-Host "  cd $($Cfg.Root)"
    Write-Host "  .\setup.ps1 -Tag $Tag"
    return $false
}

if (-not (Ensure-Ollama)) { return }

foreach ($spec in $specs) { New-VlsiModel $Cfg $spec }

Write-Host "Done. Test: ollama run $($specs[0].Model) `"Write one SVA for reset`""
