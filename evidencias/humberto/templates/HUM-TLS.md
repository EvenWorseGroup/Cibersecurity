# HUM-TLS — HTTPS certificate and TLS validation

Record observed facts only. TCP reachability and a successful `/health` response are preflight checks, not a completed HUM-TLS test.

## Test record

- Test ID: HUM-TLS
- Target hostname and port:
- Tool/version:
- Test timestamp (UTC):
- Network/TCP preflight result (informational only):
- Certificate chain trusted by the test client: PASS / FAIL / NOT TESTED / BLOCKED
- Certificate hostname/SAN matches selected hostname: PASS / FAIL / NOT TESTED / BLOCKED
- Certificate validity dates include test time: PASS / FAIL / NOT TESTED / BLOCKED
- Negotiated protocol and encryption:
- Expected: trusted hostname-valid certificate and encrypted TLS 1.2 connection (or stronger when manually verified)
- Overall outcome: PASS / FAIL / NOT TESTED / BLOCKED
- Sanitized evidence reference:
- Technical observations/remediation:

## Screenshot instructions

Capture the confirmed HTTPS hostname, negotiated TLS protocol, and certificate subject/issuer/validity dates in the approved client’s connection or certificate details view. Include the HUM-TLS test ID and UTC timestamp. Redact usernames, passwords, tokens, cookies, unrelated machine details, and any sensitive configuration. A browser lock indicator or `/health` status alone is insufficient evidence.
