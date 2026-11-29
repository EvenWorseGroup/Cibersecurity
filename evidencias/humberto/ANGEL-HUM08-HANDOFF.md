# HUM-08 handoff for Ángel — audit and monitoring correlation

**Purpose:** independently verify that one controlled unauthorized API request reaches the agreed host/application monitoring path and triggers the existing expected alert. API audit output by itself is not proof of external monitoring.

## Before the test window

Coordinator and Ángel should identify the existing log sink and alert rule, the expected alert name/severity, event retention location, observer, and the approved UTC window. Do not create or change a rule during this test. If no monitoring rule or accessible log sink exists, mark HUM-08 **BLOCKED** for the alert portion and report the missing dependency; do not invent an alert.

## Request and correlation value

1. Choose one fresh GUID and record it with the planned UTC window in the private run notes.
2. Send exactly one request from Postman, PowerShell, or Burp to `GET /api/pacientes/1001` with **no Authorization header** and `X-Correlation-ID: <GUID>`.
3. Confirm the API returns HTTP 401 and the response header `X-Correlation-ID` matches the GUID.
4. If the authorized Administrator session is available, query `GET /api/admin/auditoria` once. Verify an event with that GUID, HTTP code 401, normalized route `/api/pacientes/{id}`, UTC timestamp and denied/rejected result.
5. Ángel checks the independent configured host/application log sink for the same event, correlating GUID with UTC time, route and status. He confirms whether the agreed alert was generated and its observed timestamp/severity.

## Expected evidence

- Test ID HUM-08, target environment, tool, execution timestamp in UTC and observed HTTP status.
- The GUID and response correlation header match.
- Sanitized API audit entry or evidence reference, with route/status/UTC but no authorization header or patient content.
- Ángel's independent log and alert evidence reference, alert name/severity and timestamp. Redact secrets and unrelated host details.

Place sanitized evidence under `evidencias/humberto/requests-responses/` or `screenshots/`, then reference it in the HUM-08 result template and `evidence-index.md`. Keep original logs in the restricted monitoring system.

## Outcome boundary

- **PASS:** API correlation and Ángel's independent log plus expected alert are all verified.
- **PARTIAL:** API-side correlation is verified, but independent log/alert proof is unavailable or incomplete.
- **BLOCKED:** the request cannot be run, or monitoring infrastructure/rule/access is unavailable.
- **FAIL:** the request executes but API correlation is wrong, or the agreed existing monitoring control fails to produce its expected evidence.

Do not treat the `/api/admin/auditoria` response as the monitoring alert. Do not fabricate evidence or change monitoring configuration to force a pass.
