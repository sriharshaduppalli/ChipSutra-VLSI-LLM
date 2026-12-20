# ChipSutra-VLSI-LLM: build Ollama tags locally (no API keys).
#   .\scripts\create-all.ps1             # every modelfiles\Modelfile.<tag>
#   .\scripts\create-all.ps1 3b 7b       # just these tags
param([Parameter(ValueFromRemainingArguments = $true)][string[]]$Tags)

$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'common.ps1')
$Cfg = Get-VlsiConfig

if (-not $Tags) { $Tags = $Cfg.Tags }
$specs = @($Tags | ForEach-Object { Get-VlsiTag $Cfg $_ })

Write-Host "Building ChipSutra-VLSI VERSION=$($Cfg.Version): $($Tags -join ' ')"
foreach ($spec in $specs) { New-VlsiModel $Cfg $spec }

Write-Host "Done. Try: ollama run $($Cfg.DefaultModel)"
