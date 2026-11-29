# Humberto evidence index

| Reference | Contents | State |
|---|---|---|
| `../../tests/security/ClinicaLab-Security.postman_collection.json` | Eight HUM folders, login setup, assertions and correlation | JSON/scripts statically validated; Postman UI import not observed |
| `../../tests/security/ClinicaLab-Lab.postman_environment.json` | Optional local environment template | Blank URL/secrets |
| `../../tests/security/ClinicaLab-Remote.postman_environment.json` | Coordinator target environment and PowerShell default origin | Initial URL retained; secrets blank |
| `../../tests/security/Invoke-ClinicaLabSecurityTests.ps1` | One-command Windows PowerShell runner; JSON/CSV/Markdown outputs, separate HUM-TLS | Designed for PS 5.1; runtime unavailable on Mac |
| `../../tests/security/validation/Validate-PowerShell.ps1` and `../../.github/workflows/security-package-validation.yml` | Independent Windows PowerShell 5.1 parse-before-run, embedded Postman JavaScript, loopback-only target-guard cases, static Postman/Burp checks, and commit whitespace validation | Run 46319547831 passed parser, package, HTTP and HTTPS mismatch checks but timed out in the exact-confirmation case due to listener accept/shutdown coordination. The validator now targets a closed loopback port and expects TCP preflight and HUM-TLS to be recorded BLOCKED with exit `2` and local reports. Windows rerun pending; no API contact. Main runner and API unchanged |
| `../../tests/security/burp/requests/` | Individual raw Repeater requests | Prepared; none sent |
| `../../tests/security/burp/README.md` | Numbered Repeater instructions and expected inspection/evidence | Prepared |
| `../../tests/security/test-matrix.md` | Automation/manual/server/Ángel case matrix | All actual target outcomes NOT TESTED |
| `../../tests/security/validation/test_package.py` | Static package integrity checks | 11 checks passed locally; see `test-results.md` |
| `GUIA_EJECUCION_COORDINADOR.md` | Quick Start and complete Spanish Windows Server runbook | Prepared; no target test claimed |
| `INICIO_RAPIDO_COORDINADOR.md` | Spanish, practical coordinator handoff guide for environment checks, runner, Postman, Burp, evidence and Ángel handoff | Prepared; no target test claimed |
| `PROMPT_EJECUCION_IA_COORDINADOR.md` | Ready-to-copy Spanish prompt directing the coordinator's AI to execute and document the guide safely | Prepared; no target test claimed |
| `ANGEL-HUM08-HANDOFF.md` | Exact monitoring request/event/alert evidence procedure | Ángel coordination pending |
| `templates/HUM-TLS.md`, `templates/HUM-01.md` … `templates/HUM-08.md` | Individual result forms, including separate HTTPS/TLS test | Blank; complete after execution |
| `execution-logs/` | PowerShell JSON and Markdown output folders | `.gitignore` protects run outputs; none from target run yet |
| `screenshots/` | Sanitized Postman/Burp/audit evidence | Empty placeholders; no test screenshots claimed |
| `requests-responses/` | Sanitized request/response and monitoring references | Empty placeholders; no target requests captured |
| `test-results.md` | Current test state and validation facts | No target result claimed |
| `findings.md` | Confirmed findings/source observations | No confirmed test finding |
| `report-section.md` | Report-ready Humberto section | Reports readiness and unexecuted state |

Do not commit the generated execution output until it is sanitized and explicitly approved. Return it to Humberto through the team's approved secure channel.
