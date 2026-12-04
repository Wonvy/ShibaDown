# Run a PowerShell build script, mirror its output to the job log, and on
# failure publish the last lines as a workflow annotation. Annotations are
# readable through the public API, unlike the raw job logs.
param(
    [Parameter(Mandatory = $true)][string]$Title,
    [Parameter(Mandatory = $true)][string]$Script,
    [Parameter(ValueFromRemainingArguments = $true)][string[]]$ScriptArgs
)

$ErrorActionPreference = 'Continue'
$logDir = Join-Path (Get-Location) 'build\ci-logs'
New-Item -ItemType Directory -Force -Path $logDir | Out-Null
$safe = ($Title -replace '[^A-Za-z0-9]+', '-').Trim('-')
$log = Join-Path $logDir ($safe + '.log')

$arguments = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', $Script) + @($ScriptArgs | Where-Object { $_ -ne $null })
& powershell @arguments 2>&1 | ForEach-Object { "$_" } | Tee-Object -FilePath $log
$code = $LASTEXITCODE

if ($code -ne 0) {
    $tail = @(Get-Content -LiteralPath $log -Tail 40 -ErrorAction SilentlyContinue)
    $message = ($tail -join "`n").Replace('%', '%25').Replace("`r", '').Replace("`n", '%0A')
    Write-Output "::error title=$Title (exit $code)::$message"
    exit $code
}
exit 0
