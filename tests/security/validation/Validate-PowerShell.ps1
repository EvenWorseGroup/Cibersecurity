[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'
if ($PSVersionTable.PSVersion.Major -ne 5 -or $PSVersionTable.PSVersion.Minor -ne 1) {
    throw "This validation must run under Windows PowerShell 5.1; found $($PSVersionTable.PSVersion)."
}

$root = (Resolve-Path (Join-Path $PSScriptRoot '..\..\..')).Path
$runner = Join-Path $root 'tests\security\Invoke-ClinicaLabSecurityTests.ps1'
$validator = $MyInvocation.MyCommand.Path

foreach ($path in @($runner, $validator)) {
    $tokens = $null
    $parseErrors = $null
    [void][System.Management.Automation.Language.Parser]::ParseFile($path, [ref]$tokens, [ref]$parseErrors)
    if ($parseErrors.Count -gt 0) {
        $messages = ($parseErrors | ForEach-Object { $_.Message }) -join '; '
        throw "PowerShell parse failed for '$path': $messages"
    }
    Write-Host "PowerShell syntax OK: $([IO.Path]::GetFileName($path))"
}

foreach ($name in @('ClinicaLab-Security.postman_collection.json', 'ClinicaLab-Lab.postman_environment.json', 'ClinicaLab-Remote.postman_environment.json')) {
    $path = Join-Path $root "tests\security\$name"
    $null = Get-Content -LiteralPath $path -Raw | ConvertFrom-Json
    Write-Host "JSON parse OK: $name"
}

# Smoke only: an HTTP URL must be rejected before TCP, TLS, login, or API requests.
$tempOutput = Join-Path ([IO.Path]::GetTempPath()) ([Guid]::NewGuid().ToString('N'))
$tempStdout = [IO.Path]::GetTempFileName()
$tempStderr = [IO.Path]::GetTempFileName()
try {
    $child = Start-Process -FilePath (Join-Path $PSHOME 'powershell.exe') `
        -ArgumentList @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', "`"$runner`"", '-BaseUrl', 'http://127.0.0.1:1', '-OutputRoot', "`"$tempOutput`"") `
        -Wait -PassThru -NoNewWindow -RedirectStandardOutput $tempStdout -RedirectStandardError $tempStderr
    $smokeExitCode = $child.ExitCode
    $smokeText = ((Get-Content -LiteralPath $tempStdout -Raw) + "`n" + (Get-Content -LiteralPath $tempStderr -Raw))
    if ($smokeExitCode -ne 2 -or $smokeText -notmatch '(?i)HTTPS base URL') {
        throw "Runner guard smoke test failed (exit $smokeExitCode)."
    }
    if (Test-Path -LiteralPath $tempOutput) {
        throw 'Runner created output for rejected HTTP input; expected rejection before any API call.'
    }
    Write-Host 'Runner guard smoke OK: HTTP input rejected before network/API execution.'
}
finally {
    if (Test-Path -LiteralPath $tempOutput) { Remove-Item -LiteralPath $tempOutput -Recurse -Force }
    Remove-Item -LiteralPath $tempStdout, $tempStderr -Force -ErrorAction SilentlyContinue
}

Write-Host 'No API endpoint was contacted; this workflow validates syntax and a pre-network safety guard only.'
