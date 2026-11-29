# Burp Community Repeater procedure

These are individual HTTP/1.1 request files. PortSwigger documents sending an observed request to Repeater and then modifying/sending it; this package uses that Community Repeater workflow ([official Repeater guide](https://portswigger.net/burp/documentation/desktop/tools/repeater/http-messages)). The files contain only the raw request so they can be copied into **Burp Suite Community → Repeater** without removing explanatory prose. Do not use Scanner. Get short-lived tokens through the approved `/auth/login` flow in the Postman collection; do not construct JWTs manually. Paste tokens only into the local Repeater request and clear them before saving or capturing evidence.

## One-time setup

1. Open Burp Suite Community and choose **Temporary project** with default configuration.
2. Open **Target → Scope** and add only the coordinator-confirmed host and port. Before each send, verify Repeater’s target selector; scope membership alone does not prevent an out-of-scope send.
3. In Burp Browser, open the confirmed HTTPS origin plus `/health` once. In **Proxy → HTTP history**, right-click that `GET /health` and choose **Send to Repeater**. The new tab inherits the exact HTTPS target. If using a blank tab instead, set the Repeater target details to the confirmed hostname, port, and HTTPS before pasting.
4. Paste one raw file from `requests/` into that configured Repeater tab (duplicate the tab for the next request). Replace `{{LAB_HOST}}` with `hostname:port` (no scheme). Replace `{{CLINICO_JWT}}`, `{{ADMIN_JWT}}`, `{{PATIENT_ID}}` (exactly `1002`) and `{{CORRELATION_GUID}}` as described below.
5. Confirm that the target selector still shows the authorized hostname, port, and HTTPS. Resolve certificate trust with the server owner; do not disable verification or install a certificate system-wide.
6. Send one request once. Capture only sanitized status/body evidence in `evidencias/humberto/screenshots/`. Do not save Burp state with live tokens.

## Numbered requests

Before the API requests, perform HUM-TLS as a separate check: connect to the confirmed HTTPS origin in Burp's browser or the approved browser, inspect the server certificate for trusted chain, hostname/SAN match, and validity dates, and record the negotiated TLS protocol from the connection details. Expected: trusted certificate and encrypted TLS 1.2 or later. Capture a sanitized screenshot showing HUM-TLS, hostname, certificate details and protocol. TCP reachability or a successful `/health` response alone is only preflight and is not HUM-TLS. Record the observed protocol; the PowerShell runner specifically checks TLS 1.2 for Windows PowerShell 5.1 compatibility.

| # | File / case | Replace | Send and expect | Inspect / screenshot |
|---|---|---|---|---|
| 1 | `HUM-01-no-bearer.http` | `LAB_HOST` | GET once; expect 401 | No patient fields. Capture status and sanitized body. |
| 2 | `HUM-02-invalid-jwt.http` | `LAB_HOST` only | GET once; synthetic malformed token; expect 401 | No stack/JWT internals in body or `WWW-Authenticate`; capture sanitized error response. |
| 3 | `HUM-03-clinico-audit.http` | `LAB_HOST`, `CLINICO_JWT` | GET once with authorized Clinico token; expect 403 | No audit records. Redact Authorization and audit content. |
| 4 | `HUM-04-clinico-patient-idor.http` | `LAB_HOST`, `CLINICO_JWT`, set `PATIENT_ID` to `1002` | GET once with Clinico assigned to 1001; expect 404 | Generic response and no patient 1002 fields. Redact any patient data. |
| 5 | `HUM-05a-admin-patient.http` | `LAB_HOST`, `ADMIN_JWT` | GET once; expect 200 | Confirm schema fields exist. Hide all values in screenshot. |
| 6 | `HUM-05b-admin-audit.http` | `LAB_HOST`, `ADMIN_JWT` | GET once; expect 200 | JSON array and no token/password fields. Redact user/event details. |
| 7 | `HUM-06a-malformed-json.http` | `LAB_HOST` only | POST once; expect 400 | No parser exception/stack/path. Body is intentionally malformed; Content-Length is 17 bytes. |
| 8 | `HUM-06b-missing-fields.http` | `LAB_HOST` only | POST once; expect 400 | Controlled validation response. Content-Length is 2 bytes. |
| 9 | `HUM-07-failed-login-disclosure.http` | `LAB_HOST` only | POST once; fake values only; expect 401 | Generic message, no echo/token/SQL/JWT details. Content-Length is 60 bytes. Do not substitute real credentials. |
| 10 | `HUM-08-correlation.http` | `LAB_HOST`, fresh GUID | Coordinate with Ángel, send once; expect 401 and returned matching `X-Correlation-ID` | Save UTC/GUID and sanitized status. Ángel separately confirms event and agreed alert; this response alone is not monitoring proof. |

A correct status alone does not establish PASS. Review the response content, record the exact observed status and UTC timestamp, and link the sanitized screenshot. Remove `Authorization`, cookies, login values, patient values, and any secret before saving. Do not store raw requests containing a live JWT.
