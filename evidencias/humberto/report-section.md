# 10. Humberto — ClinicaLab security testing package and results

## 10.1 Scope and objective

Humberto prepared a low-volume security-testing package for the existing, coordinator-owned ClinicaLab integration on Windows Server 2019, IIS, ASP.NET Core and SQL Server. It evaluates authentication, malformed JWT rejection, role authorization, patient-level access, permitted Administrator access, input validation, response disclosure, and audit/monitoring correlation. The documented initial origin is `https://192.168.223.128:8443`; the coordinator confirms the reachable URL and authorized test window.

Only fictional IDs 1001 and 1002 are in scope. The API's normal SQL-backed application code was restored unchanged; no authentication, authorization, database or business logic was changed for this test package.

## 10.2 Deliverables and execution method

The package contains a Postman Collection Runner collection and environment templates, a Windows PowerShell 5.1-oriented one-command API runner, individual Burp Community Repeater requests, an eight-case API test matrix plus separate HUM-TLS, a Spanish coordinator Quick Start/runbook, one return template per test, a dedicated HUM-08/Ángel handoff, evidence folders, and static package checks. The runner prompts for URL and authorized credentials, performs a separately recorded certificate-validating TLS 1.2 handshake, then checks TCP and HTTPS health, requires exact target confirmation, and writes timestamped sanitized JSON/CSV/Markdown results. It does not install .NET, SQL or Docker and does not disable TLS certificate verification.

## 10.3 Results

HUM-TLS and HUM-01–HUM-08 have **NOT TESTED** status against the real Windows deployment. The Mac could not execute PowerShell or complete Postman/Burp UI workflows in this session. No real HTTP requests, Windows logs, alerts, screenshots, or test outcomes are claimed. HUM-08 additionally requires Ángel to verify an independent log sink and the agreed existing alert.

| ID | Scenario | Expected behavior | Real deployment status |
|---|---|---|---|
| HUM-TLS | HTTPS certificate and TLS session | Trusted chain/hostname, valid dates, encrypted TLS 1.2 | NOT TESTED |
| HUM-01 | Missing Bearer | 401; no patient data | NOT TESTED |
| HUM-02 | Malformed JWT | 401; no internal diagnostics | NOT TESTED |
| HUM-03 | Clinico requests audit route | 403; no audit records | NOT TESTED |
| HUM-04 | Clinico assigned to 1001 requests 1002 | Generic 404; no patient data | NOT TESTED |
| HUM-05 | Administrator reads patient and audit | Both 200; documented schema | NOT TESTED |
| HUM-06 | Malformed JSON and missing required fields | 400 for both; no parser internals | NOT TESTED |
| HUM-07 | Synthetic failed login | 401; no input echo or internal detail | NOT TESTED |
| HUM-08 | Audit and monitoring correlation | API event plus independent host log and alert | NOT TESTED |

## 10.4 Static checks and limits

Static checks validate JSON, Postman JavaScript syntax, case/status/URL consistency, environment secret placeholders, individual Burp request formatting and content lengths, PowerShell contract markers, expected evidence files, and Git whitespace. A Windows PowerShell 5.1 workflow has been added to parse the package scripts and smoke-test rejection of HTTP input without contacting an API. It has not run yet and does not claim API execution. These checks do not prove Postman import, Burp connectivity or application security. Windows PowerShell 5.1 is unavailable on the Mac. Postman import was gated by the signed-out client. Burp Community did not expose a usable Repeater workspace. A prior .NET test restore failed with `NU1301` because the Mac could not resolve `api.nuget.org`; that is not a result against the deployed API.

## 10.5 Dependencies and handoff

The coordinator must confirm authorized reachable HTTPS URL, active API/SQL, fictional records, and disposable Clinico/Administrator accounts. Ángel must confirm the independent log and existing alert for HUM-08. If the monitoring rule/sink is absent, mark that portion BLOCKED or PARTIAL and report the dependency. Return the sanitized execution folder and completed templates using the approved secure channel. Review all evidence before updating this report or claiming completion.

The project plan names `evidencias/humberto/`, which is the package's final evidence path. Humberto's explicitly selected branch remains `feature/humbertos`; the earlier suggested `feature/testing-humberto` was not adopted to avoid changing the active branch.
