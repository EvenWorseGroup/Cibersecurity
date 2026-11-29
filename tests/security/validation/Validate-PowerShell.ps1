[CmdletBinding()]
param()

Set-StrictMode -Version 2.0
$ErrorActionPreference = 'Stop'
if ($PSVersionTable.PSVersion.Major -ne 5 -or $PSVersionTable.PSVersion.Minor -ne 1) {
    throw "This validation must run under Windows PowerShell 5.1; found $($PSVersionTable.PSVersion)."
}
Write-Host "Validation host: Windows PowerShell $($PSVersionTable.PSVersion) ($([Environment]::OSVersion.VersionString))"

$root = (Resolve-Path (Join-Path $PSScriptRoot '..\..\..')).Path
$runner = Join-Path $root 'tests\security\Invoke-ClinicaLabSecurityTests.ps1'
$validator = $MyInvocation.MyCommand.Path
$collection = $null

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
    $json = Get-Content -LiteralPath $path -Raw | ConvertFrom-Json
    if ($name -eq 'ClinicaLab-Security.postman_collection.json') { $collection = $json }
    Write-Host "JSON parse OK: $name"
}

# Validate every embedded Postman JavaScript event with the Node runtime included
# on the hosted Windows runner. This is syntax validation only, never API execution.
$node = Get-Command node -ErrorAction SilentlyContinue
if (-not $node) { throw 'Node.js was not found on this Windows validation runner; embedded Postman scripts were not syntax-checked.' }
$tempRoot = Join-Path ([IO.Path]::GetTempPath()) ([Guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $tempRoot | Out-Null
try {
    $scriptIndex = 0
    foreach ($item in $collection.item) {
        $stack = New-Object System.Collections.Stack
        $stack.Push($item)
        while ($stack.Count -gt 0) {
            $current = $stack.Pop()
            $events = if ($current.PSObject.Properties['event']) { @($current.event) } else { @() }
            foreach ($event in $events) {
                if ($event.script -and $event.script.exec) {
                    $scriptIndex++
                    $jsPath = Join-Path $tempRoot ("postman-{0}.js" -f $scriptIndex)
                    [IO.File]::WriteAllText($jsPath, (@($event.script.exec) -join "`n"), [System.Text.UTF8Encoding]::new($false))
                    $nodeOutput = & $node.Source --check $jsPath 2>&1
                    if ($LASTEXITCODE -ne 0) { throw "Embedded Postman script $scriptIndex failed Node syntax validation: $nodeOutput" }
                }
            }
            $children = if ($current.PSObject.Properties['item']) { @($current.item) } else { @() }
            foreach ($child in $children) { $stack.Push($child) }
        }
    }
    if ($scriptIndex -eq 0) { throw 'No embedded Postman scripts were found to validate.' }
    Write-Host "Embedded Postman JavaScript syntax OK: $scriptIndex script(s)."
}
finally { Remove-Item -LiteralPath $tempRoot -Recurse -Force -ErrorAction SilentlyContinue }

$runnerText = Get-Content -LiteralPath $runner -Raw
foreach ($id in @('HUM-01','HUM-02','HUM-03','HUM-04','HUM-05','HUM-06','HUM-07','HUM-08','HUM-TLS')) {
    if ($runnerText -notmatch [regex]::Escape($id)) { throw "Runner is missing required case $id." }
}
if (-not $runnerText.Contains('exit $exitCode') -or -not $runnerText.Contains('$exitCode = 1') -or -not $runnerText.Contains('$exitCode = 2')) {
    throw 'Runner exit-code contract is incomplete; expected exit 0 success, 1 executed findings, and 2 blocked/configuration rejection.'
}
if ($runnerText -match '(?im)^\s*Write-(?:Host|Error|Output)\b[^\r\n]*(?:\$clinicoPassword|\$adminPassword|\$clinicoToken|\$adminToken)') {
    throw 'Runner appears to write a password or authorization token variable to console output.'
}
Write-Host 'Runner contract OK: 0 completed without FAIL/BLOCKED, 1 findings, 2 blocked or rejected before completion; no credential variables sent to console writers.'

function Test-ExpectedGuardResult {
    param([int]$ExitCode, [string]$Output)
    return ($ExitCode -eq 2 -and $Output -match '(?i)HTTPS origin only')
}
function Normalize-ProcessText {
    param([string]$Value)
    return (($Value -replace '[\s\uFEFF]+', ' ').Trim())
}
function Get-CombinedChildDiagnostic {
    param([object]$ProcessResult)
    return (Normalize-ProcessText ($ProcessResult.StdOut + "`n" + $ProcessResult.StdErr))
}
foreach ($code in @(0, 1, 3, 255)) {
    if (Test-ExpectedGuardResult -ExitCode $code -Output 'Invalid configuration: use an HTTPS origin only.') {
        throw "Unexpected exit code $code was incorrectly accepted as a successful guard rejection."
    }
}
if (-not (Test-ExpectedGuardResult -ExitCode 2 -Output 'Invalid configuration: use an HTTPS origin only.')) {
    throw 'The intentional exit-code 2 guard contract is not recognized.'
}
Write-Host 'Exit-code classifier regression OK: only exact exit 2 plus HTTPS-guard message passes.'

New-Item -ItemType Directory -Path $tempRoot | Out-Null

function Invoke-RunnerChild {
    param(
        [string]$BaseUrl,
        [string]$OutputRoot,
        [string]$InputText = '',
        [System.Net.Sockets.TcpListener]$StopListenerOnConnect,
        [int]$TimeoutMs = 30000
    )
    function ConvertTo-PowerShellLiteral {
        param([string]$Value)
        return "'" + $Value.Replace("'", "''") + "'"
    }
    $wrapperPath = Join-Path ([IO.Path]::GetTempPath()) (([Guid]::NewGuid().ToString('N')) + '.ps1')
    $wrapperText = @"
function Read-Host {
    param([string]`$Prompt, [switch]`$AsSecureString)
    if (`$Prompt -eq 'Type the exact target URL above to continue') {
        Write-Host 'VALIDATOR_CONFIRMATION_PROMPT_REACHED'
    }
    [Environment]::GetEnvironmentVariable('CLINICALAB_VALIDATION_CONFIRMATION')
}
`$global:LASTEXITCODE = 0
try {
    & $(ConvertTo-PowerShellLiteral $runner) -BaseUrl $(ConvertTo-PowerShellLiteral $BaseUrl) -OutputRoot $(ConvertTo-PowerShellLiteral $OutputRoot)
}
catch {
    [Console]::Error.WriteLine(`$_.ToString())
    exit 1
}
`$runnerExitCode = `$LASTEXITCODE
exit `$runnerExitCode
"@
    $wrapperTokens = $null
    $wrapperParseErrors = $null
    [void][System.Management.Automation.Language.Parser]::ParseInput($wrapperText, [ref]$wrapperTokens, [ref]$wrapperParseErrors)
    if ($wrapperParseErrors.Count -gt 0) {
        $wrapperMessages = ($wrapperParseErrors | ForEach-Object { '{0}:{1}: {2}' -f $_.Extent.StartLineNumber, $_.Extent.StartColumnNumber, $_.Message }) -join '; '
        throw "Generated child wrapper failed Windows PowerShell parsing: $wrapperMessages"
    }
    [IO.File]::WriteAllText($wrapperPath, $wrapperText, [System.Text.UTF8Encoding]::new($true))
    $psi = New-Object System.Diagnostics.ProcessStartInfo
    $psi.FileName = Join-Path $PSHOME 'powershell.exe'
    $psi.Arguments = '-NoProfile -ExecutionPolicy Bypass -File "' + $wrapperPath + '"'
    $psi.UseShellExecute = $false
    $psi.CreateNoWindow = $true
    $psi.RedirectStandardOutput = $true
    $psi.RedirectStandardError = $true
    $psi.EnvironmentVariables['CLINICALAB_VALIDATION_CONFIRMATION'] = $InputText
    $started = Get-Date
    $child = $null
    try {
        $child = New-Object System.Diagnostics.Process
        $child.StartInfo = $psi
        if (-not $child.Start()) { throw 'Could not start Windows PowerShell child process.' }
        $stdoutTask = $child.StandardOutput.ReadToEndAsync()
        $stderrTask = $child.StandardError.ReadToEndAsync()
        $networkObserved = $false
        $deadline = [DateTime]::UtcNow.AddMilliseconds($TimeoutMs)
        while (-not $child.HasExited) {
            if ($StopListenerOnConnect -and -not $networkObserved -and $StopListenerOnConnect.Pending()) {
                $accepted = $StopListenerOnConnect.AcceptTcpClient()
                $accepted.Close()
                $StopListenerOnConnect.Stop()
                $networkObserved = $true
            }
            if ($child.WaitForExit(50)) { break }
            if ([DateTime]::UtcNow -ge $deadline) {
                try { $child.Kill() } catch { }
                $child.WaitForExit()
                throw "Runner child process exceeded ${TimeoutMs}ms and was terminated."
            }
        }
        # Drain async reads after exit so captured streams are complete.
        $child.WaitForExit()
        $end = Get-Date
        $out = $stdoutTask.Result
        $err = $stderrTask.Result
        return [pscustomobject]@{ ExitCode=$child.ExitCode; StdOut=$out; StdErr=$err; ElapsedMs=[int](($end-$started).TotalMilliseconds); NetworkObserved=$networkObserved }
    }
    finally {
        if ($child) { $child.Dispose() }
        Remove-Item -LiteralPath $wrapperPath -Force -ErrorAction SilentlyContinue
    }
}

# Negative guard regression uses only a loopback listener. If the runner tries
# HTTP, the listener's pending accept detects it. No external endpoint is used.
$listener = [System.Net.Sockets.TcpListener]::new([Net.IPAddress]::Loopback, 0)
$listener.Start()
$port = ([System.Net.IPEndPoint]$listener.LocalEndpoint).Port
$httpOutput = Join-Path $tempRoot 'http-output'
try {
    $http = Invoke-RunnerChild -BaseUrl "http://127.0.0.1:$port" -OutputRoot $httpOutput
    $httpDiagnostic = Get-CombinedChildDiagnostic $http
    if (-not (Test-ExpectedGuardResult -ExitCode $http.ExitCode -Output $httpDiagnostic)) {
        throw "HTTP guard failed: expected exact exit 2 and HTTPS requirement; got exit $($http.ExitCode). stdout=[$($http.StdOut)]; stderr=[$($http.StdErr)]"
    }
    if (Test-Path -LiteralPath $httpOutput) { throw 'HTTP guard created output despite rejecting the target before network execution.' }
    $deadline = [DateTime]::UtcNow.AddMilliseconds(500)
    while ([DateTime]::UtcNow -lt $deadline -and -not $listener.Pending()) { Start-Sleep -Milliseconds 25 }
    if ($listener.Pending()) { throw 'Runner attempted a TCP connection to the loopback HTTP target before rejecting it.' }
    Write-Host "HTTP guard regression OK: exact exit 2, HTTPS requirement shown, no loopback connection ($($http.ElapsedMs)ms)."

    # A valid HTTPS URL must pass the scheme guard and reach the explicit target
    # confirmation prompt. A deliberately wrong confirmation stops before network.
    $httpsOutput = Join-Path $tempRoot 'https-output'
    $https = Invoke-RunnerChild -BaseUrl "https://127.0.0.1:$port" -OutputRoot $httpsOutput -InputText 'https://wrong.invalid'
    $httpsText = Get-CombinedChildDiagnostic $https
    $selectedAt = $httpsText.IndexOf("Selected target: https://127.0.0.1:$port", [StringComparison]::OrdinalIgnoreCase)
    $noticeAt = $httpsText.IndexOf('Confirm this is the authorized ClinicaLab laboratory target', [StringComparison]::OrdinalIgnoreCase)
    $promptAt = $httpsText.IndexOf('VALIDATOR_CONFIRMATION_PROMPT_REACHED', [StringComparison]::OrdinalIgnoreCase)
    $rejectedAt = $httpsText.IndexOf('Target confirmation did not match', [StringComparison]::OrdinalIgnoreCase)
    $schemeRejected = $httpsText -match '(?i)Invalid configuration: use an HTTPS origin only'
    if ($https.ExitCode -ne 2 -or $selectedAt -lt 0 -or $noticeAt -le $selectedAt -or $promptAt -le $noticeAt -or $rejectedAt -le $promptAt -or $schemeRejected) {
        throw "HTTPS guard sequence failed: expected target display, confirmation notice, prompt reached, then exact mismatch rejection (exit $($https.ExitCode)). Output: $httpsText"
    }
    if (Test-Path -LiteralPath $httpsOutput) { throw 'HTTPS confirmation rejection created output before authorization.' }
    if ($listener.Pending()) { throw 'Runner attempted a TCP connection before exact HTTPS target confirmation.' }
    Write-Host 'HTTPS scheme regression OK: target display and confirmation notice preceded the expected mismatch rejection; no network connection.'

    # Pin the actual coordinator comparison and verify the exact-value case. This
    # source-level regression avoids advancing into API checks or a mock endpoint.
    if (-not $runnerText.Contains("`$script:BaseUri.Scheme -ne 'https'") -or -not $runnerText.Contains("`$confirm.TrimEnd('/') -cne `$canonical")) {
        throw 'Runner no longer compares the typed confirmation with the displayed canonical HTTPS target.'
    }
    $canonicalTestTarget = "https://127.0.0.1:$port"
    $typedCorrectTarget = $canonicalTestTarget
    if ($typedCorrectTarget.TrimEnd('/') -cne $canonicalTestTarget) {
        throw 'An exact HTTPS confirmation was incorrectly classified as a mismatch.'
    }
    $confirmationCompareAt = $runnerText.IndexOf('$confirm.TrimEnd', [StringComparison]::Ordinal)
    $firstTcpAt = $runnerText.IndexOf('$tcp = Invoke-TcpPreflight', [StringComparison]::Ordinal)
    if ($confirmationCompareAt -lt 0 -or $firstTcpAt -le $confirmationCompareAt) {
        throw 'Runner network preflight must remain after successful target confirmation.'
    }
    Write-Host 'Correct confirmation contract OK: exact target comparison passes; runner network preflight remains after confirmation.'

    # With the exact URL supplied, prove the runner gets past confirmation and
    # reaches the loopback TCP preflight. Close that one connection and stop the
    # listener so later TLS/API connectivity is reported as a separate failure.
    $correctOutput = Join-Path $tempRoot 'correct-confirmation-output'
    $correctTarget = "https://127.0.0.1:$port"
    $correct = Invoke-RunnerChild -BaseUrl $correctTarget -OutputRoot $correctOutput -InputText $correctTarget -StopListenerOnConnect $listener
    $correctText = Get-CombinedChildDiagnostic $correct
    if (-not $correct.NetworkObserved -or $correct.ExitCode -ne 1 -or $correctText -notmatch '(?i)VALIDATOR_CONFIRMATION_PROMPT_REACHED' -or $correctText -notmatch '(?i)FAIL\s*:\s*[1-9]' -or $correctText -notmatch '(?i)Results:') {
        throw "Correct-confirmation test did not pass target validation and reach the separate local TLS/connectivity result (exit $($correct.ExitCode)). Output: $correctText"
    }
    $runDirectories = @(Get-ChildItem -LiteralPath $correctOutput -Directory -ErrorAction SilentlyContinue)
    if ($runDirectories.Count -ne 1) { throw 'Correct confirmation did not generate exactly one local result folder.' }
    foreach ($name in @('results.json','results.csv','results.md')) {
        if (-not (Test-Path -LiteralPath (Join-Path $runDirectories[0].FullName $name) -PathType Leaf)) {
            throw "Correct-confirmation connectivity run did not generate $name."
        }
    }
    $correctReport = Get-Content -LiteralPath (Join-Path $runDirectories[0].FullName 'results.json') -Raw | ConvertFrom-Json
    $tlsOutcome = @($correctReport.tests | Where-Object { $_.testId -eq 'HUM-TLS' })
    $healthOutcome = @($correctReport.tests | Where-Object { $_.testId -eq 'PREFLIGHT-HTTPS' })
    if ($tlsOutcome.Count -ne 1 -or $tlsOutcome[0].outcome -ne 'FAIL' -or $healthOutcome.Count -ne 1 -or $healthOutcome[0].outcome -ne 'BLOCKED') {
        throw 'Local TLS and HTTPS-health connectivity outcomes were not reported separately after correct target confirmation.'
    }
    Write-Host 'Correct HTTPS confirmation regression OK: exact target accepted; local TCP preflight observed; later TLS failure reported separately with exit 1 and reports generated.'

    # Malformed config must fail clearly and also remain network-free.
    $badOutput = Join-Path $tempRoot 'malformed-output'
    $bad = Invoke-RunnerChild -BaseUrl 'not-a-url' -OutputRoot $badOutput
    $badDiagnostic = Get-CombinedChildDiagnostic $bad
    if ($bad.ExitCode -ne 2 -or $badDiagnostic -notmatch '(?i)Invalid configuration: enter an absolute HTTPS base URL') {
        throw "Malformed target configuration did not fail clearly (exit $($bad.ExitCode)). stdout=[$($bad.StdOut)]; stderr=[$($bad.StdErr)]"
    }
    if (Test-Path -LiteralPath $badOutput) { throw 'Malformed target configuration created output before it was validated.' }
    Write-Host 'Malformed URL regression OK: clear configuration error, exact exit 2, no output.'
}
finally {
    $listener.Stop()
    Remove-Item -LiteralPath $tempRoot -Recurse -Force -ErrorAction SilentlyContinue
}

Write-Host 'No API endpoint was contacted; this workflow validates Windows PowerShell, package assets, and local pre-network safety guards only.'
