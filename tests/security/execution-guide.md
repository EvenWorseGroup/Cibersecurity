# Execution overview

Full, standalone procedure: `evidencias/humberto/GUIA_EJECUCION_COORDINADOR.md`.

1. From the repository root in Windows PowerShell 5.1, run `.\tests\security\Invoke-ClinicaLabSecurityTests.ps1`. Confirm the displayed HTTPS origin by typing it exactly. Enter authorized usernames and hidden passwords when prompted.
2. Review the UTC run directory printed by the script. It contains sanitized JSON and Markdown summaries.
3. Reproduce/inspect with the Postman collection in one Collection Runner sequence; keep Save responses off and credentials local-only.
4. For manual checks, use individual files under `burp/requests/` following `burp/README.md`.
5. Coordinate HUM-08 with Ángel using `evidencias/humberto/ANGEL-HUM08-HANDOFF.md`.
6. Fill one result template per test and return sanitized evidence. Do not report a security PASS before evidence review.
