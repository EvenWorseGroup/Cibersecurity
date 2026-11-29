# Humberto test execution record

- **Branch:** `feature/humbertos`
- **Target:** coordinator-owned Windows Server 2019 lab
- **Real target status:** HUM-TLS and HUM-01 through HUM-08 remain **NOT TESTED**. The package contains no fabricated request results or screenshots.

## Validation actually performed on the Mac

- Confirmed branch `feature/humbertos`, HEAD `13cae51`, and restored `src/api/Program.cs` to baseline. Removed the Development-only fictional store and local test runner because coordinator tests use the already deployed SQL-backed API.
- Static source review of the actual controllers, models, auth service, authorization setup, audit middleware/store, SQL seed contract and README to align request paths/payloads/statuses.
- Postman collection and environment JSON parsing; JavaScript syntax parsing of every pre-request and test script with Node.
- Eleven static package validation tests for HUM IDs/statuses, variable URL usage, secret-free environments, PowerShell/TLS/CSV contract markers, evidence structure, Windows workflow declaration and Burp request formatting/content lengths; all 11 passed on the Mac.
- Python source parsing in memory; whitespace scan and `git diff --check`.
- No HTTP request was sent to the remote VM and no HUM test was executed against the real deployment.

## Tool execution limits

Windows PowerShell is not installed on this Mac, so the new Windows PowerShell 5.1-oriented runner could not be executed or parser-validated here. The Windows 2022 workflow that will parse the scripts and exercise a no-network invalid-HTTP guard has been added but has not run. Postman Desktop was signed out in Lightweight API Client mode and its Import action required sign-in; no account was supplied. Burp Suite Community opened to a blank startup screen without a usable Repeater workspace. Thus JSON/script parsing does not prove Windows parsing, UI import or tool execution.

An earlier `dotnet test tests/api/ClinicaSecurityApi.Tests.csproj -c Release` attempt failed at NuGet restore with `NU1301` because DNS could not resolve `api.nuget.org`. The package no longer changes API source or depends on the Mac local harness; this prior failure is not a result for the coordinator deployment.

## Coordinator execution status

| ID | Status | Required next action |
|---|---|---|
| HUM-TLS | NOT TESTED | From the approved client, verify certificate chain, hostname/SAN, validity, and negotiated protocol; save screenshot evidence. |
| HUM-01 | NOT TESTED | Run once against the authorized IIS API. |
| HUM-02 | NOT TESTED | Run once; inspect body and auth challenge for detail leakage. |
| HUM-03 | NOT TESTED | Requires authorized Clinico account. |
| HUM-04 | NOT TESTED | Requires Clinico assigned to fictional 1001 and patient 1002. |
| HUM-05 | NOT TESTED | Requires Administrator and both expected resources. |
| HUM-06 | NOT TESTED | Record both malformed JSON and missing-fields status. |
| HUM-07 | NOT TESTED | Use synthetic invalid values only. |
| HUM-08 | NOT TESTED | Coordinator request plus Ángel's independent host-log and alert verification. |

After each run, fill the test-specific templates, save only sanitized evidence, and update `test-matrix.md`, `findings.md`, and `evidence-index.md`. Do not mark an outcome PASS based on source review, JSON parsing, or an HTTP status alone.
