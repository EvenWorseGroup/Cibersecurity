[CmdletBinding()]
param(
    [string]$BaseUrl,
    [string]$OutputRoot = (Join-Path $PSScriptRoot '..\..\evidencias\humberto\execution-logs')
)

Set-StrictMode -Version 2.0
$ErrorActionPreference = 'Stop'

function Get-DefaultBaseUrl {
    $path = Join-Path $PSScriptRoot 'ClinicaLab-Remote.postman_environment.json'
    if (-not (Test-Path -LiteralPath $path -PathType Leaf)) { throw 'Remote Postman environment file is missing.' }
    try { $environment = Get-Content -LiteralPath $path -Raw | ConvertFrom-Json }
    catch { throw 'Remote Postman environment is invalid JSON.' }
    $entry = $environment.values | Where-Object { $_.key -eq 'baseUrl' } | Select-Object -First 1
    if (-not $entry -or [string]::IsNullOrWhiteSpace([string]$entry.value)) { throw 'Remote Postman environment has no baseUrl.' }
    return [string]$entry.value
}

function ConvertFrom-SecureInput {
    param([Security.SecureString]$Value)
    $pointer = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($Value)
    try { return [Runtime.InteropServices.Marshal]::PtrToStringBSTR($pointer) }
    finally { [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($pointer) }
}

function Add-Result {
    param(
        [string]$Id, [string]$Objective, [string]$Expected,
        [AllowNull()][Nullable[int]]$Status,
        [AllowNull()][object[]]$Statuses,
        [bool]$Passed, [string]$Details,
        [ValidateSet('PASS','FAIL','BLOCKED','NOT TESTED')][string]$OutcomeOverride
    )
    if ($OutcomeOverride) { $outcome = $OutcomeOverride }
    elseif ($null -eq $Status) { $outcome = 'BLOCKED' }
    elseif (-not $Passed) { $outcome = 'FAIL' }
    else { $outcome = 'PASS' }
    $script:Results.Add([pscustomobject][ordered]@{
        testId = $Id
        objective = $Objective
        targetEnvironment = $script:BaseUri.GetLeftPart([UriPartial]::Authority)
        tool = "Windows PowerShell $($PSVersionTable.PSVersion) / HttpClient"
        executionUtc = [DateTime]::UtcNow.ToString('o')
        expectedResult = $Expected
        actualHttpStatus = $Status
        actualHttpStatuses = @($Statuses)
        outcome = $outcome
        technicalObservations = $Details
        evidenceReference = "execution-logs/$script:RunName/results.json"
        remediationRecommendation = ''
    })
}

function Add-Blocked {
    param([string]$Id, [string]$Objective, [string]$Expected, [string]$Reason)
    Add-Result -Id $Id -Objective $Objective -Expected $Expected -Status $null -Statuses @() -Passed $false -Details $Reason
}

function Invoke-TcpPreflight {
    param([Uri]$Target)
    $client = New-Object System.Net.Sockets.TcpClient
    try {
        $async = $client.BeginConnect($Target.DnsSafeHost, $Target.Port, $null, $null)
        if (-not $async.AsyncWaitHandle.WaitOne(5000, $false)) {
            return [pscustomobject]@{ Passed = $false; Category = 'Server unavailable or port inaccessible (TCP timeout).' }
        }
        $client.EndConnect($async)
        return [pscustomobject]@{ Passed = $true; Category = 'TCP reachable.' }
    }
    catch { return [pscustomobject]@{ Passed = $false; Category = 'Server unavailable, DNS resolution failed, or port inaccessible.' } }
    finally { $client.Close() }
}

function Invoke-TlsCheck {
    param([Uri]$Target)
    $tcp = New-Object System.Net.Sockets.TcpClient
    $ssl = $null
    try {
        $tcp.Connect($Target.DnsSafeHost, $Target.Port)
        # AuthenticateAsClient with the explicit host and no custom callback uses
        # Windows chain and hostname validation; TLS 1.2 is the PS 5.1 baseline.
        $ssl = [System.Net.Security.SslStream]::new($tcp.GetStream(), $false)
        $ssl.AuthenticateAsClient($Target.DnsSafeHost, $null, [System.Security.Authentication.SslProtocols]::Tls12, $true)
        $certificate = [System.Security.Cryptography.X509Certificates.X509Certificate2]::new($ssl.RemoteCertificate)
        $isTls12 = ($ssl.IsAuthenticated -and $ssl.IsEncrypted -and $ssl.SslProtocol -eq [System.Security.Authentication.SslProtocols]::Tls12)
        $category = if ($isTls12) { 'Certificate chain/hostname validated; encrypted TLS 1.2 session negotiated.' } else { 'TLS session did not meet the required authenticated, encrypted TLS 1.2 behavior.' }
        return [pscustomobject]@{
            Passed = $isTls12
            Protocol = [string]$ssl.SslProtocol
            Subject = [string]$certificate.Subject
            Issuer = [string]$certificate.Issuer
            NotBeforeUtc = $certificate.NotBefore.ToUniversalTime().ToString('o')
            NotAfterUtc = $certificate.NotAfter.ToUniversalTime().ToString('o')
            Category = $category
        }
    }
    catch {
        return [pscustomobject]@{ Passed = $false; Protocol = ''; Subject = ''; Issuer = ''; NotBeforeUtc = ''; NotAfterUtc = ''; Category = 'TLS connection failed certificate validation or TLS 1.2 negotiation; inspect the approved server certificate and TLS configuration.' }
    }
    finally {
        if ($null -ne $ssl) { $ssl.Dispose() }
        $tcp.Close()
    }
}

function Invoke-LabRequest {
    param(
        [string]$Method, [string]$Path,
        [AllowNull()][string]$Body = $null,
        [AllowNull()][string]$Bearer = $null,
        [AllowNull()][string]$CorrelationId = $null
    )
    $request = [System.Net.Http.HttpRequestMessage]::new(
        [System.Net.Http.HttpMethod]::new($Method),
        ($script:BaseUri.GetLeftPart([UriPartial]::Authority) + $Path)
    )
    [void]$request.Headers.Accept.ParseAdd('application/json')
    if (-not [string]::IsNullOrEmpty($Bearer)) {
        $request.Headers.Authorization = [System.Net.Http.Headers.AuthenticationHeaderValue]::new('Bearer', $Bearer)
    }
    if (-not [string]::IsNullOrEmpty($CorrelationId)) { [void]$request.Headers.Add('X-Correlation-ID', $CorrelationId) }
    if ($null -ne $Body) { $request.Content = [System.Net.Http.StringContent]::new($Body, [Text.Encoding]::UTF8, 'application/json') }
    try {
        $response = $script:Client.SendAsync($request).GetAwaiter().GetResult()
        try {
            $content = $response.Content.ReadAsStringAsync().GetAwaiter().GetResult()
            $headers = @{}
            foreach ($header in $response.Headers) { $headers[$header.Key] = ($header.Value -join ',') }
            return [pscustomobject]@{ Status = [int]$response.StatusCode; Body = $content; Headers = $headers; Error = $null }
        }
        finally { $response.Dispose() }
    }
    catch {
        $baseException = $_.Exception.GetBaseException()
        $kind = $baseException.GetType().Name
        $category = if ($baseException.Message -match '(?i)certificate|SSL|TLS|trust|authentication failed') {
            'TLS certificate is untrusted or TLS negotiation failed.'
        } elseif ($baseException.Message -match '(?i)refused|timed out|name resolution|could not be resolved|connect') {
            'Server unavailable or port inaccessible.'
        } else { "Transport failure ($kind); no HTTP status was received." }
        return [pscustomobject]@{ Status = $null; Body = ''; Headers = @{}; Error = $category }
    }
    finally { $request.Dispose() }
}

function Get-Login {
    param([string]$Username, [string]$Password, [string]$RoleLabel)
    $body = @{ nombreUsuario = $Username; contrasena = $Password } | ConvertTo-Json -Compress
    $reply = Invoke-LabRequest -Method 'POST' -Path '/auth/login' -Body $body
    if ($reply.Error) { return [pscustomobject]@{ Token = $null; Status = $null; Error = $reply.Error } }
    if ($reply.Status -ne 200) {
        return [pscustomobject]@{ Token = $null; Status = $reply.Status; Error = "${RoleLabel} login failed; verify the authorized account and role (HTTP $($reply.Status)). Response omitted." }
    }
    try {
        $parsed = $reply.Body | ConvertFrom-Json
        if ([string]::IsNullOrWhiteSpace([string]$parsed.token) -or $parsed.tipoToken -ne 'Bearer') {
            return [pscustomobject]@{ Token = $null; Status = $reply.Status; Error = "${RoleLabel} login response did not match the expected contract; response omitted." }
        }
        return [pscustomobject]@{ Token = [string]$parsed.token; Status = $reply.Status; Error = $null }
    }
    catch { return [pscustomobject]@{ Token = $null; Status = $reply.Status; Error = "${RoleLabel} login response was not valid JSON; response omitted." } }
}

function Test-NoInternalDetail {
    param([string]$Text)
    return ($Text -notmatch '(?i)stack.?trace|JsonException|SqlException|IDX\d+|error_description|Jwt:Key|BEGIN PRIVATE KEY| at [\w.]+\(')
}

function Write-RunReports {
    $counts = [ordered]@{ PASS = 0; FAIL = 0; BLOCKED = 0; PARTIAL = 0; 'NOT TESTED' = 0 }
    foreach ($item in $script:Results) { if ($counts.Contains($item.outcome)) { $counts[$item.outcome]++ } }
    $finished = [DateTime]::UtcNow.ToString('o')
    $report = [pscustomobject][ordered]@{
        runId = $script:RunName
        startedUtc = $script:StartedUtc
        finishedUtc = $finished
        target = $script:BaseUri.GetLeftPart([UriPartial]::Authority)
        PowerShellVersion = [string]$PSVersionTable.PSVersion
        statusCounts = $counts
        # Windows PowerShell 5.1 can throw "Argument types do not match" when
        # an array subexpression wraps a New-Object List[object]. Convert using
        # the list API so result generation works on the coordinator's runtime.
        tests = $script:Results.ToArray()
        sensitiveValuesIncluded = $false
        note = 'Response bodies, passwords, and Bearer tokens are excluded. HUM-08 requires independent monitoring evidence from Ángel.'
    }
    $report | ConvertTo-Json -Depth 8 | Set-Content -LiteralPath (Join-Path $script:RunDirectory 'results.json') -Encoding UTF8
    $lines = New-Object System.Collections.Generic.List[string]
    $lines.Add('# ClinicaLab security test run'); $lines.Add('')
    $lines.Add("- Run: $($script:RunName)")
    $lines.Add("- Target: $($script:BaseUri.GetLeftPart([UriPartial]::Authority))")
    $lines.Add("- Started UTC: $($script:StartedUtc)")
    $lines.Add("- Finished UTC: $finished")
    $lines.Add("- PowerShell: $($PSVersionTable.PSVersion)"); $lines.Add('')
    $lines.Add('| Outcome | Count |'); $lines.Add('|---|---:|')
    foreach ($key in $counts.Keys) { $lines.Add("| $key | $($counts[$key]) |") }
    $lines.Add(''); $lines.Add('| Test | Outcome | Actual HTTP status(es) | Expected | Observation |'); $lines.Add('|---|---|---|---|---|')
    foreach ($item in $script:Results) {
        $actual = if ($item.actualHttpStatuses.Count) { $item.actualHttpStatuses -join ', ' } elseif ($null -ne $item.actualHttpStatus) { [string]$item.actualHttpStatus } else { '—' }
        $observation = ([string]$item.technicalObservations -replace '\|', '\\|')
        $lines.Add("| $($item.testId) | $($item.outcome) | $actual | $($item.expectedResult) | $observation |")
    }
    $lines.Add(''); $lines.Add('No passwords, Bearer tokens, response bodies, cookies, or authorization headers are included.')
    $lines.Add('HUM-08 is PARTIAL until Ángel confirms independent log and alert evidence.')
    $lines | Set-Content -LiteralPath (Join-Path $script:RunDirectory 'results.md') -Encoding UTF8
    $csvRows = foreach ($item in $script:Results) {
        [pscustomobject][ordered]@{
            testId = $item.testId
            outcome = $item.outcome
            actualHttpStatus = $item.actualHttpStatus
            actualHttpStatuses = (@($item.actualHttpStatuses) -join '; ')
            expectedResult = $item.expectedResult
            technicalObservations = $item.technicalObservations
            executionUtc = $item.executionUtc
            evidenceReference = $item.evidenceReference
        }
    }
    $csvRows | Export-Csv -LiteralPath (Join-Path $script:RunDirectory 'results.csv') -NoTypeInformation -Encoding UTF8
    return $counts
}

$script:StartedUtc = [DateTime]::UtcNow.ToString('o')
$script:RunName = [DateTime]::UtcNow.ToString('yyyyMMddTHHmmssZ')
$script:RunDirectory = Join-Path $OutputRoot $script:RunName
$script:Results = New-Object System.Collections.Generic.List[object]
$script:BaseUri = $null
$script:Client = $null
$clinicoToken = $null
$adminToken = $null
$clinicoLogin = $null
$adminLogin = $null
$clinicoPassword = $null
$adminPassword = $null
$clinicoSecure = $null
$adminSecure = $null
$exitCode = 0

try {
    if ($PSVersionTable.PSVersion.Major -lt 5 -or ($PSVersionTable.PSVersion.Major -eq 5 -and $PSVersionTable.PSVersion.Minor -lt 1)) {
        throw 'Windows PowerShell 5.1 or later is required.'
    }
    Add-Type -AssemblyName System.Net.Http
    $defaultUrl = Get-DefaultBaseUrl
    if ([string]::IsNullOrWhiteSpace($BaseUrl)) {
        $entered = Read-Host "API HTTPS base URL [$defaultUrl]"
        if ([string]::IsNullOrWhiteSpace($entered)) { $BaseUrl = $defaultUrl } else { $BaseUrl = $entered.Trim() }
    }
    $parsed = $null
    if (-not [Uri]::TryCreate($BaseUrl, [UriKind]::Absolute, [ref]$parsed)) { throw 'Invalid configuration: enter an absolute HTTPS base URL.' }
    $script:BaseUri = $parsed
    if ($script:BaseUri.Scheme -ne 'https' -or [string]::IsNullOrWhiteSpace($script:BaseUri.Host) -or $script:BaseUri.Query -or $script:BaseUri.Fragment -or $script:BaseUri.AbsolutePath -ne '/') {
        throw 'Invalid configuration: use an HTTPS origin only (scheme, host and optional port; no path or query).'
    }
    $canonical = $script:BaseUri.GetLeftPart([UriPartial]::Authority).TrimEnd('/')
    Write-Host "Selected target: $canonical"
    Write-Host 'Confirm this is the authorized ClinicaLab laboratory target for the approved test window.'
    $confirm = Read-Host 'Type the exact target URL above to continue'
    if ($confirm.TrimEnd('/') -cne $canonical) { throw 'Target confirmation did not match; no request was sent.' }

    New-Item -ItemType Directory -Path $script:RunDirectory -Force | Out-Null
    $tcp = Invoke-TcpPreflight -Target $script:BaseUri
    if (-not $tcp.Passed) {
        Add-Result -Id 'PREFLIGHT-TCP' -Objective 'Read-only TCP connectivity preflight' -Expected 'Target port accepts TCP' -Status $null -Statuses @() -Passed $false -Details $tcp.Category
        foreach ($id in 'HUM-TLS','HUM-01','HUM-02','HUM-03','HUM-04','HUM-05','HUM-06','HUM-07','HUM-08') { Add-Blocked $id 'Not run; TCP preflight failed' 'No HUM request sent' $tcp.Category }
        $exitCode = 2
    }
    else {
        # Default HttpClient certificate/hostname validation stays enabled. TLS is pinned to 1.2 for Windows PowerShell 5.1 compatibility.
        [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
        $tls = Invoke-TlsCheck -Target $script:BaseUri
        $tlsDetails = if ($tls.Passed) { "$($tls.Category) Protocol=$($tls.Protocol); Subject=$($tls.Subject); Issuer=$($tls.Issuer); ValidityUtc=$($tls.NotBeforeUtc) to $($tls.NotAfterUtc)." } else { $tls.Category }
        Add-Result -Id 'HUM-TLS' -Objective 'HTTPS certificate validation and TLS connection' -Expected 'Trusted certificate valid for the selected hostname; encrypted TLS 1.2 connection' -Status $null -Statuses @($tls.Protocol) -Passed $tls.Passed -Details $tlsDetails -OutcomeOverride $(if ($tls.Passed) { 'PASS' } else { 'FAIL' })
        $handler = New-Object System.Net.Http.HttpClientHandler
        $handler.AllowAutoRedirect = $false
        $script:Client = [System.Net.Http.HttpClient]::new($handler)
        $script:Client.Timeout = [TimeSpan]::FromSeconds(15)
        $health = Invoke-LabRequest -Method 'GET' -Path '/health'
        if ($health.Error -or $health.Status -ne 200) {
            $reason = if ($health.Error) { $health.Error } else { "Health returned HTTP $($health.Status); no HUM request sent." }
            Add-Result -Id 'PREFLIGHT-HTTPS' -Objective 'HTTPS certificate and health preflight' -Expected 'Trusted HTTPS and HTTP 200 at /health' -Status $health.Status -Statuses @($health.Status) -Passed $false -Details $reason
            foreach ($id in 'HUM-01','HUM-02','HUM-03','HUM-04','HUM-05','HUM-06','HUM-07','HUM-08') { Add-Blocked $id 'Not run; HTTPS/health preflight failed' 'No HUM request sent' $reason }
            $exitCode = 2
        }
        else {
            Write-Host 'TCP, HTTPS certificate validation, and /health succeeded.'
            $clinicoName = Read-Host 'Authorized Clinico test username'
            $adminName = Read-Host 'Authorized Administrador test username'
            $clinicoSecure = Read-Host 'Clinico password (hidden)' -AsSecureString
            $adminSecure = Read-Host 'Administrador password (hidden)' -AsSecureString
            $clinicoPassword = ConvertFrom-SecureInput $clinicoSecure
            $adminPassword = ConvertFrom-SecureInput $adminSecure
            try {
                $clinicoLogin = Get-Login -Username $clinicoName -Password $clinicoPassword -RoleLabel 'Clinico'
                $adminLogin = Get-Login -Username $adminName -Password $adminPassword -RoleLabel 'Administrador'
            }
            finally {
                $clinicoPassword = $null; $adminPassword = $null
                $clinicoSecure.Dispose(); $adminSecure.Dispose()
            }
            foreach ($login in @(
                [pscustomobject]@{ Id='AUTH-CLINICO'; Label='Clinico'; Result=$clinicoLogin },
                [pscustomobject]@{ Id='AUTH-ADMIN'; Label='Administrador'; Result=$adminLogin }
            )) {
                $good = ($login.Result.Status -eq 200 -and $null -ne $login.Result.Token)
                $outcome = if ($good) { 'PASS' } elseif ($null -eq $login.Result.Status -or $login.Result.Status -eq 401) { 'BLOCKED' } else { 'FAIL' }
                $detail = if ($login.Result.Error) { $login.Result.Error } else { 'Login succeeded; Bearer token withheld.' }
                $remediation = if ($outcome -eq 'BLOCKED') { 'Confirm test account existence, role, and credentials with the API owner.' } else { '' }
                $script:Results.Add([pscustomobject][ordered]@{
                    testId=$login.Id; objective="Authorized $($login.Label) login precondition"
                    targetEnvironment=$script:BaseUri.GetLeftPart([UriPartial]::Authority)
                    tool="Windows PowerShell $($PSVersionTable.PSVersion) / HttpClient"
                    executionUtc=[DateTime]::UtcNow.ToString('o'); expectedResult='HTTP 200; token in process memory only'
                    actualHttpStatus=$login.Result.Status; actualHttpStatuses=@($login.Result.Status)
                    outcome=$outcome; technicalObservations=$detail
                    evidenceReference="execution-logs/$script:RunName/results.json"
                    remediationRecommendation=$remediation
                })
            }
            $clinicoToken = $clinicoLogin.Token; $adminToken = $adminLogin.Token

            $r = Invoke-LabRequest -Method 'GET' -Path '/api/pacientes/1001'
            $safe = $r.Body -notmatch '(?i)Paciente Demo|motivoConsulta|"edad"'
            Add-Result 'HUM-01' 'Missing Bearer token' 'HTTP 401 and no patient data' $r.Status @($r.Status) ($r.Status -eq 401 -and $safe) $(if ($r.Error) { $r.Error } else { 'Unauthenticated response checked in memory.' })

            $r = Invoke-LabRequest -Method 'GET' -Path '/api/pacientes/1001' -Bearer 'not.a.valid.jwt'
            $challenge = [string]$r.Headers['WWW-Authenticate']
            Add-Result 'HUM-02' 'Malformed JWT rejection and safe failure' 'HTTP 401 without internal diagnostics' $r.Status @($r.Status) ($r.Status -eq 401 -and (Test-NoInternalDetail ($r.Body + ' ' + $challenge))) $(if ($r.Error) { $r.Error } else { 'Body and authentication challenge checked in memory.' })

            if ($clinicoToken) {
                $r = Invoke-LabRequest -Method 'GET' -Path '/api/admin/auditoria' -Bearer $clinicoToken
                $safe = $r.Body -notmatch '(?i)IdCorrelacion|CodigoHttp|"usuario"'
                Add-Result 'HUM-03' 'Clinico denied audit endpoint' 'HTTP 403 and no audit records' $r.Status @($r.Status) ($r.Status -eq 403 -and $safe) $(if ($r.Error) { $r.Error } else { 'Authorization result and body checked in memory.' })

                $r = Invoke-LabRequest -Method 'GET' -Path '/api/pacientes/1002' -Bearer $clinicoToken
                $safe = $r.Body -notmatch '(?i)Paciente Demo Dos|Revisión médica ficticia|"edad"'
                Add-Result 'HUM-04' 'Clinico patient-level IDOR restriction' 'HTTP 404 and no patient 1002 fields' $r.Status @($r.Status) ($r.Status -eq 404 -and $safe) $(if ($r.Error) { $r.Error } else { 'Cross-patient response checked in memory.' })
            }
            else {
                Add-Blocked 'HUM-03' 'Clinico role authorization' 'HTTP 403' 'Clinico login precondition failed; see AUTH-CLINICO.'
                Add-Blocked 'HUM-04' 'Clinico patient-level authorization' 'HTTP 404' 'Clinico login precondition failed; see AUTH-CLINICO.'
            }

            if ($adminToken) {
                $patient = Invoke-LabRequest -Method 'GET' -Path '/api/pacientes/1002' -Bearer $adminToken
                $patientValid = $false
                if ($patient.Status -eq 200) {
                    try {
                        $p = $patient.Body | ConvertFrom-Json
                        $patientValid = ($p.id -eq 1002 -and $p.nombre -is [string] -and ($p.edad -is [int] -or $p.edad -is [long] -or $p.edad -is [double]) -and $p.motivoConsulta -is [string])
                    } catch { $patientValid = $false }
                }
                $audit = Invoke-LabRequest -Method 'GET' -Path '/api/admin/auditoria' -Bearer $adminToken
                $auditValid = $false
                if ($audit.Status -eq 200) {
                    try { $auditValid = (($audit.Body | ConvertFrom-Json) -is [array] -and $audit.Body -notmatch '(?i)"(token|password|contrasena|jwtKey)"') }
                    catch { $auditValid = $false }
                }
                $status = if ($null -eq $patient.Status -or $null -eq $audit.Status) { $null } else { $patient.Status }
                Add-Result 'HUM-05' 'Administrator authorized resource access' 'HTTP 200 for patient and audit; expected schemas' $status @("patient=$($patient.Status)","audit=$($audit.Status)") ($patientValid -and $auditValid) 'Both schemas checked in memory; values omitted.'
            }
            else { Add-Blocked 'HUM-05' 'Administrator authorized resource access' 'HTTP 200 for both resources' 'Administrator login precondition failed; see AUTH-ADMIN.' }

            $malformed = Invoke-LabRequest -Method 'POST' -Path '/auth/login' -Body '{"nombreUsuario":'
            $missing = Invoke-LabRequest -Method 'POST' -Path '/auth/login' -Body '{}'
            $status = if ($null -eq $malformed.Status -or $null -eq $missing.Status) { $null } else { $malformed.Status }
            $safe = Test-NoInternalDetail ($malformed.Body + ' ' + $missing.Body)
            Add-Result 'HUM-06' 'Malformed JSON and missing required fields' 'HTTP 400 for both; no parser internals' $status @("malformed=$($malformed.Status)","missing=$($missing.Status)") ($malformed.Status -eq 400 -and $missing.Status -eq 400 -and $safe) 'Both validation responses checked in memory; bodies omitted.'

            $fake = '{"nombreUsuario":"user.invalid","contrasena":"invalid-only"}'
            $r = Invoke-LabRequest -Method 'POST' -Path '/auth/login' -Body $fake
            $safe = (Test-NoInternalDetail $r.Body) -and $r.Body -notmatch '(?i)user\.invalid|invalid-only|"token"\s*:' -and -not $r.Headers.ContainsKey('Set-Cookie')
            Add-Result 'HUM-07' 'Failed-login information disclosure' 'HTTP 401; no echo/token/cookie/internal detail' $r.Status @($r.Status) ($r.Status -eq 401 -and $safe) 'Synthetic invalid values only; body and headers checked in memory.'

            $guid = [Guid]::NewGuid().ToString('D')
            $r = Invoke-LabRequest -Method 'GET' -Path '/api/pacientes/1001' -CorrelationId $guid
            if ($adminToken) { $audit = Invoke-LabRequest -Method 'GET' -Path '/api/admin/auditoria' -Bearer $adminToken }
            else { $audit = [pscustomobject]@{ Status=$null; Body=''; Headers=@{}; Error='Admin login precondition failed.' } }
            $eventFound = $false
            if ($audit.Status -eq 200) {
                try { $events = $audit.Body | ConvertFrom-Json; $eventFound = [bool]($events | Where-Object { $_.idCorrelacion -eq $guid -and $_.codigoHttp -eq 401 -and $_.ruta -eq '/api/pacientes/{id}' -and $_.fechaUtc }) }
                catch { $eventFound = $false }
            }
            $returnedGuid = [string]$r.Headers['X-Correlation-ID']
            $apiMatch = ($r.Status -eq 401 -and $returnedGuid -eq $guid -and $eventFound)
            if ($null -eq $r.Status) { $outcome='BLOCKED'; $note=$r.Error }
            elseif (-not $adminToken -or $null -eq $audit.Status) { $outcome='PARTIAL'; $note='Controlled request observed; API audit lookup incomplete.' }
            elseif (-not $apiMatch) { $outcome='FAIL'; $note='API correlation did not match request GUID, status, route, or UTC event.' }
            else { $outcome='PARTIAL'; $note='API-side correlation verified; independent host log and alert require Ángel.' }
            $script:Results.Add([pscustomobject][ordered]@{
                testId='HUM-08'; objective='Application audit and independent monitoring correlation'
                targetEnvironment=$script:BaseUri.GetLeftPart([UriPartial]::Authority)
                tool="Windows PowerShell $($PSVersionTable.PSVersion) / HttpClient + Ángel review"
                executionUtc=[DateTime]::UtcNow.ToString('o')
                expectedResult='HTTP 401 and matching API audit event plus independent host log and agreed alert'
                actualHttpStatus=$r.Status; actualHttpStatuses=@("unauthorized=$($r.Status)","audit-query=$($audit.Status)")
                outcome=$outcome; technicalObservations="$note Correlation GUID: $guid; no response body retained."
                evidenceReference="execution-logs/$script:RunName/results.json; independent monitoring evidence pending"
                remediationRecommendation='If the configured event or alert is absent, report the monitoring dependency; do not fabricate evidence.'
            })
            $clinicoToken=$null; $adminToken=$null
        }
    }
}
catch {
    $safeType = $_.Exception.GetBaseException().GetType().Name
    if ($null -ne $script:BaseUri) { Add-Blocked 'RUNNER' 'Configuration/runtime prerequisite' 'Runner completes safely' "Execution stopped ($safeType). No secret values or response body are recorded." }
    Write-Error "Runner stopped safely: $($_.Exception.Message)" -ErrorAction Continue
    $exitCode = 2
}
finally {
    $clinicoToken=$null; $adminToken=$null
    $clinicoLogin=$null; $adminLogin=$null
    $clinicoPassword=$null; $adminPassword=$null
    $clinicoSecure=$null; $adminSecure=$null
    if ($null -ne $script:Client) { $script:Client.Dispose() }
    if (Test-Path -LiteralPath $script:RunDirectory -PathType Container) {
        $counts = Write-RunReports
        Write-Host ''
        Write-Host 'Outcome summary:'
        foreach ($key in $counts.Keys) { Write-Host ("  {0}: {1}" -f $key, $counts[$key]) }
        Write-Host "Results: $script:RunDirectory (results.json, results.csv, and results.md)"
        Write-Host 'No passwords, Bearer tokens, cookies, authorization headers, or response bodies were written.'
        if ($counts.FAIL -gt 0) { $exitCode = 1 }
        elseif ($counts.BLOCKED -gt 0 -and $exitCode -eq 0) { $exitCode = 2 }
    }
}
exit $exitCode
