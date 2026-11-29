# ClinicaLab security testing package

This package is for Humberto's eight API security checks plus the separately recorded HUM-TLS connection/certificate test against the already-deployed ClinicaLab Windows Server API. The coordinator does not need to install .NET, SQL Server, Docker, or rebuild the API.

## Main command

From the repository root in Windows PowerShell 5.1:

```powershell
.\tests\security\Invoke-ClinicaLabSecurityTests.ps1
```

The script reads the default origin from `ClinicaLab-Remote.postman_environment.json`, prompts for a reachable HTTPS origin, requires typing the exact target as confirmation, records a distinct HUM-TLS certificate-validating TLS 1.2 handshake, then runs TCP and HTTPS `/health` preflights, securely prompts for both accounts, executes HUM-01–08, and writes timestamped `results.json`, `results.csv`, and `results.md`. Preflight does not count as HUM-TLS. It does not disable TLS verification or persist credentials, tokens, auth headers, or response bodies. HUM-08 remains PARTIAL pending Ángel's independent monitoring evidence.

## Coordinator requirements and dependencies

For the PowerShell one-command path, the coordinator needs Windows Server 2019 or a compatible Windows workstation with built-in Windows PowerShell 5.1, network reachability to the authorized HTTPS origin, an approved test window, and the authorized Clinico and Administrator test accounts/passwords. No PowerShell modules, .NET SDK, SQL client, Docker, Postman, Burp, or Mac tools are required for that automated path. The coordinator confirms the reachable HTTPS address and supplies the accounts; passwords are entered at runtime and are never committed. Postman Desktop and Burp Suite Community are optional manual/reproduction tools and must be installed separately to use those paths. HUM-08 also depends on Ángel's existing monitoring/log access and alert evidence.

## Package inventory

- `ClinicaLab-Security.postman_collection.json`: eight HUM folders, setup logins, assertions, variable-driven URLs and correlation flow.
- `ClinicaLab-Lab.postman_environment.json`: optional local environment template with blank base URL/secrets.
- `ClinicaLab-Remote.postman_environment.json`: coordinator environment, initial URL retained; the PowerShell runner reads its `baseUrl` default.
- `Invoke-ClinicaLabSecurityTests.ps1`: primary Windows PowerShell 5.1-oriented runner; no extra modules or SDK.
- `burp/requests/` and `burp/README.md`: individual raw Repeater requests and numbered manual steps.
- `validation/test_package.py`: static checks only, not API security tests.
- `validation/Validate-PowerShell.ps1` and `.github/workflows/security-package-validation.yml`: Windows PowerShell 5.1 parser, embedded Postman JavaScript syntax check, strict runner exit-code checks, and loopback-only no-network guard regressions. The workflow also runs `validation/test_package.py` for the Postman/Burp package contract. These checks do not execute API tests.

The hosted workflow uses the Windows 2022 runner's preinstalled Node.js (for embedded JavaScript syntax) and Python (for the package contract suite); these are CI validation dependencies only. The coordinator's one-command PowerShell runner requires neither runtime.

The runner process exit contract is `0` when execution completes without FAIL/BLOCKED outcomes, `1` when tests ran and at least one outcome is FAIL, and `2` when configuration, preflight, or another blocking condition stops completion. The CI wrapper explicitly propagates the invoked runner's `$LASTEXITCODE`; it initializes that value before invocation and reads it immediately afterward. stdout and stderr remain separate in the captured result, while assertions check both streams together. In CI, the HTTP guard requires exit `2` plus the HTTPS-origin rejection message and no loopback connection. The HTTPS wrong-confirmation case separately requires exit `2` plus the intentional mismatch diagnostic, after the target display, confirmation notice, and a test shim marker proving `Read-Host` was reached; it also requires no loopback connection. The shim supplies its synthetic confirmation through a child-process environment variable rather than redirected stdin, avoiding the BOM observed in Windows PowerShell 5.1 input. Captured output whitespace is normalized. For the correct-confirmation case, the shim supplies the exact target and proves confirmation succeeds before connectivity work. It then targets a closed loopback port: the runner records TCP preflight as BLOCKED (and HUM-TLS as BLOCKED because TLS cannot begin without TCP), exits `2`, and generates temporary JSON/CSV/Markdown reports. This deterministic local failure avoids a TLS handshake and contacts no real or mock API. The exact-confirmation comparison is checked against the runner source with literal checks; unexpected exit codes fail.
- Coordinator procedure: `evidencias/humberto/GUIA_EJECUCION_COORDINADOR.md`.
- Ángel monitoring handoff: `evidencias/humberto/ANGEL-HUM08-HANDOFF.md`.
- Per-test return forms: `evidencias/humberto/templates/HUM-TLS.md` and `HUM-01.md` through `HUM-08.md`.

## Postman variable safety

The login post-response scripts save Bearer tokens with `pm.variables.set`, which Postman scopes to the current request/Collection Runner run; tokens are not written into the environment or exported collection. Duplicate the remote environment into a personal, unshared local copy before entering credentials; set the passwords as local/secure values, and leave Collection Runner **Save responses** disabled. The login scripts clear the password variables after authentication. Run setup login requests and protected checks in the same collection run. The checked-in environment templates contain no credentials or tokens.

If Postman requires sign-in to import on a workstation, do not stop the assignment or create/share an account for this package: use the PowerShell runner for the automated run. Static file validation is not a claim that Postman UI import or execution was observed.

## API contract checked against source

| Method and route | Access | Behavior |
|---|---|---|
| `GET /health` | Public | 200 health response |
| `POST /auth/login` | Public | `nombreUsuario`, `contrasena`; 200 token response; 400 invalid model; 401 invalid credentials |
| `GET /api/pacientes/{id}` | Bearer JWT | 401 missing/invalid; Clinico assigned patient 200, other patient 404; Administrator existing patient 200 |
| `GET /api/admin/auditoria` | Administrator | 401 unauthenticated; 403 Clinico; 200 Administrator |

The API source documents `clinico.demo` as assigned to 1001 and `admin.demo` as Administrator. Confirm the deployed test accounts/roles before execution. Current real target outcomes are NOT TESTED; see `test-matrix.md` and `evidencias/humberto/test-results.md`.
