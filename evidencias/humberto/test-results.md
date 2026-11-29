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

Windows PowerShell is not installed on this Mac, so the runner could not be run locally. However, Windows Actions run `46323691156` subsequently parsed both package scripts and passed the no-network PowerShell guard/report regressions on Windows PowerShell 5.1. Postman Desktop was signed out in Lightweight API Client mode and its Import action required sign-in; no account was supplied. Burp Suite Community opened to a blank startup screen without a usable Repeater workspace. Therefore, Actions verifies script parsing and its isolated runner paths, but Postman/Burp UI import and real-target execution have not been observed.

An earlier `dotnet test tests/api/ClinicaSecurityApi.Tests.csproj -c Release` attempt failed at NuGet restore with `NU1301` because DNS could not resolve `api.nuget.org`. On 2026-11-29, after NuGet access became available, the same local API integration suite passed **19/19** on .NET 10.0.15. These tests use the repository's in-memory test host and generated test credentials; they do not contact the Windows VM, IIS, SQL Server, or the authorized deployment. This is API contract evidence, not a result for Humberto's real-target security tests.

## Windows GitHub Actions validation

- Workflow run `46235607790` on `feature/humbertos` used Windows Server 2022 / Windows PowerShell 5.1. PowerShell parsing succeeded for both package scripts, and JSON parsing succeeded for the Postman collection and both environments. Its guard check failed before the runner's intentional exit code could be asserted because `Write-Error` inherited `$ErrorActionPreference = 'Stop'`.
- The runner error path was adjusted to continue after `Write-Error`. Follow-up run `46313031183` again parsed both scripts and all three JSON files, and the child runner returned the intended exit code `2`. The validator still failed because its text assertion expected `HTTPS base URL`, while the runner's actual clear rejection text is `HTTPS origin only`. Thus the latest failure is a validator-message mismatch, not an unexpected runner exit.
- The validator was iteratively corrected to check exact exit-code/message contracts, exercise HTTP against a temporary loopback listener and verify no connection is pending, verify HTTPS reaches the `Read-Host` confirmation prompt using a test-only shim, check exact/mismatched confirmation semantics and malformed URL handling, and validate embedded Postman JavaScript. Its shim passes a synthetic answer through a child environment variable, avoiding the BOM observed in redirected standard input. Later Windows CI results below confirm the final correction.
- Run `46314679629` (commit `0daf6255fe4ae435250e8044af159fe969301993`) passed parsing, JSON, embedded JavaScript, exit-code classifier, and HTTP loopback checks. Its HTTPS confirmation regression failed because captured PowerShell output wrapped the selected URL and mismatch diagnostic across lines; the log also showed a leading BOM on redirected stdin. The runner reached the HTTPS confirmation path and correctly reported a mismatch. The validator now normalizes captured whitespace and supplies the synthetic answer through a prompt-recording shim/environment variable instead of stdin; the main runner's behavior is unchanged.
- Run `46316252919` (commit `5efa83ee52ba998c0f04fc8efcfd146dd01337cb`) failed while parsing the validator at line 184: the nested single-quote regex caused an unexpected `]` and cascading parse errors. The current correction replaces those source-expression regex checks with literal string checks, adds a workflow parser step before the validator, and includes a correct-confirmation loopback preflight case. It has not yet run on Windows PowerShell 5.1.
- Run `46318100429` (commit `691c8f6f6cb754aee77f33a5a4248dcf880d531a`) passed parser, Postman JSON/JavaScript, and exit-classifier checks, then failed the HTTP guard assertion. The runner wrote the intended HTTPS-only error and set its documented code `2`; the generated wrapper invoked it with `&` but ended normally without propagating `$LASTEXITCODE`, so `Process.ExitCode` was `0`. The diagnostic was present in redirected child output; the assertion report did not label stdout and stderr separately. The correction propagates the nested script exit code from the wrapper and preserves/displays both captured streams separately. It has not yet run on Windows PowerShell 5.1.
- The validator distinguishes HTTP rejection (exit 2, HTTPS diagnostic, no connection), HTTPS with wrong confirmation (exit 2, mismatch diagnostic after the prompt marker, no connection), and exact confirmation (the exact target advances to local TCP preflight, which is recorded BLOCKED against a closed loopback port; HUM-TLS is separately recorded BLOCKED because TCP could not connect, exit 2, and temporary JSON/CSV/Markdown reports). This tests target guards and local connectivity handling only; no actual API test was sent.
- Run `46319547831` (commit `eaf562b58cad28518a1625d5e3f669c527f766a3`) parsed the PowerShell scripts, validated Postman JSON/JavaScript, and passed the exit-code classifier, HTTP rejection, HTTPS scheme/prompt/mismatch, and static exact-confirmation checks. It timed out in the correct-confirmation case because the test's listener-accept/shutdown setup was race-prone. The follow-up switched to a closed loopback port; run `46323691156` below validates that deterministic path.
- Run `46320354285` (commit `77f6f0ec1a07984f190738e385334075bc71f1b1`) passed PowerShell 5.1 parsing, package JSON/JavaScript checks, HTTP rejection, and HTTPS wrong-confirmation. In the exact-confirmation case, the runner reached target confirmation but failed to create its report with `Argument types do not match`; Windows PowerShell 5.1 can throw this when `@(...)` wraps a `New-Object System.Collections.Generic.List[object]`. The runner was fixed to convert its results using `.ToArray()`, and the subsequent run `46323691156` below confirms the correction.
- Run `46323691156` (commit `766171c7937b29e0420236f01fe9c7be7169179a`) passed on Windows Server 2022 / Windows PowerShell 5.1. It parsed both scripts; passed HTTP rejection, HTTPS scheme/mismatch, exact-confirmation with closed-loopback TCP preflight and JSON/CSV/Markdown report generation, and malformed-URL regressions; passed all 11 Postman/Burp package checks; and passed `git diff --check`. No real API endpoint was contacted. This is the current green CI result.
- The Windows workflow validates the package and runner's isolated local paths only. Neither the latest Actions run nor the local API TestServer suite contacted the deployed ClinicaLab API; HUM-TLS and HUM-01 through HUM-08 remain NOT TESTED against the real deployment.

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
