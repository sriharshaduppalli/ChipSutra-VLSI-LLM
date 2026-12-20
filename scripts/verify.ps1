# Smoke-test a built tag through the Ollama HTTP API.
param(
    [string]$Model,
    [string]$Prompt = 'Write one SVA property for async reset deassertion sync to clk. Output SV only.'
)
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'common.ps1')
$Cfg = Get-VlsiConfig
if (-not $Model) { $Model = $Cfg.DefaultModel }

$exe = Get-OllamaExe $Cfg
if (-not $exe) { throw "Ollama not found. Install it from $($Cfg.OllamaDownloadUrl)" }
& $exe show $Model *> $null
if ($LASTEXITCODE -ne 0) {
    throw "Model $Model is missing. Run .\scripts\create-all.ps1"
}

$body = @{
    model = $Model
    stream = $false
    messages = @(@{ role = 'user'; content = $Prompt })
} | ConvertTo-Json -Depth 5

$result = Invoke-RestMethod -Method Post -Uri "$($Cfg.OllamaUrl)/api/chat" -ContentType 'application/json' -Body $body
$text = [string]$result.message.content
Write-Host $text.Substring(0, [Math]::Min(500, $text.Length))
Write-Host "`n[verify] OK - model $Model responded"
