# Humberto security test matrix

**Actual integration target:** coordinator-owned Windows Server 2019 / IIS / ASP.NET Core / SQL Server. **Current status:** HUM-TLS and HUM-01–08 have not been executed against the actual target; all remain NOT TESTED. The automated PowerShell runner checks API behavior but cannot prove independent monitoring for HUM-08. Postman provides a sequential Collection Runner path. Burp cases are manual and supplemental.

| ID | Automated PowerShell | Postman Collection Runner | Manual Burp | Expected result / content review | Actual target status |
|---|---|---|---|---|---|
| HUM-TLS | Yes; independent certificate-validating TLS 1.2 handshake | HTTPS client connection only; keep as its own result | Yes; verify HTTPS target certificate/connection details | Trusted chain and hostname, valid dates, encrypted TLS 1.2; screenshot certificate and negotiated connection details | NOT TESTED |
| HUM-01 | Yes | Yes | Yes | 401; no patient fields | NOT TESTED |
| HUM-02 | Yes | Yes | Yes | 401; no JWT details, stack or verbose challenge | NOT TESTED |
| HUM-03 | Yes, if Clinico login succeeds | Yes | Yes | 403; no audit records | NOT TESTED |
| HUM-04 | Yes, if Clinico login succeeds | Yes | Yes | Generic 404; no patient 1002 data | NOT TESTED |
| HUM-05 | Yes, if Admin login succeeds; patient + audit | Yes; patient + audit | Yes; patient + audit | Both 200; patient schema and audit array; no sensitive fields in exported evidence | NOT TESTED |
| HUM-06 | Yes; malformed + missing fields | Yes; malformed + missing fields | Yes; two raw requests | 400 each; no parser/stack diagnostics | NOT TESTED |
| HUM-07 | Yes | Yes | Yes | 401 generic; no input echo, token, cookie or internal details | NOT TESTED |
| HUM-08 | API correlation only; always needs external review | API correlation only; always needs external review | Controlled request plus coordinated review | 401; matching response/header/API event; Ángel independently confirms host log and agreed alert | NOT TESTED |

## Preconditions and boundaries

- All cases require a coordinator-confirmed URL, approved scope/window, reachable API and valid HTTPS certificate.
- **HUM-TLS is a separate security test.** TCP and `/health` are transport/connectivity preflights and do not count as its result. HUM-TLS passes only after a TLS handshake validates the certificate chain and hostname, confirms certificate validity dates, and records an encrypted TLS 1.2 session. Capture the selected HTTPS hostname, negotiated protocol, certificate subject/issuer/validity, and test ID in a sanitized screenshot; do not show credentials or tokens.
- HUM-03/04 need a disposable Clinico account assigned to fictional record 1001. HUM-05/HUM-08 audit lookup need an authorized Administrator account. The runner prompts for credentials; it does not provision users.
- HUM-05 requires fictional record 1002 to exist. Do not change clinical records from this test package.
- HUM-08 requires Ángel's monitoring rule/sink, observer and evidence. The process-local audit endpoint is not the independent monitoring check.
- Burp checks are manual Repeater checks. They do not replace or add request volume beyond the single controlled sequence.

## Outcome definitions

- **PASS:** actually executed; all expected HTTP and content/security checks verified.
- **FAIL:** executed and a security/control defect was observed.
- **PARTIAL:** some required evidence verified but one or more independent checks remain.
- **BLOCKED:** an external precondition prevented execution.
- **NOT TESTED:** not executed.

## Per-test result record

Use the matching `evidencias/humberto/templates/HUM-TLS.md` or `HUM-0N.md` file. Record actual target, tool/version, preconditions, UTC time, every subcheck status, sanitized evidence reference, observations and remediation. Never pre-fill a success. Remove credentials, JWTs, cookies, Authorization headers, signing keys, and unnecessary patient values before returning evidence.
