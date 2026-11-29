# HUM test result template

Copy the relevant section below for each HUM test. Record observed facts only; never fill PASS before execution and evidence review.

## Common metadata

- Test ID:
- Target environment / confirmed API origin:
- Tool and version:
- Preconditions verified:
- Execution date and timestamp (UTC):
- Expected result:
- Actual result:
- Actual HTTP status (include each subcheck):
- Outcome: PASS / FAIL / PARTIAL / BLOCKED / NOT TESTED
- Evidence path/reference:
- Technical observations:
- Remediation recommendation (if a defect is confirmed):
- Reviewer and review date (UTC):

## HUM-01 — Missing Bearer

- Was Authorization absent? yes/no
- Was patient or clinical data returned? yes/no; describe fields only:

## HUM-02 — Malformed JWT

- Was the synthetic malformed token rejected? yes/no
- Any stack/JWT validation detail in body or WWW-Authenticate? yes/no; sanitized note:

## HUM-03 — Clinico role authorization

- Clinico account role verified? yes/no
- Did audit request return 403 with no records? yes/no

## HUM-04 — Patient IDOR

- Clinico is assigned to fictional 1001? yes/no
- Did request for 1002 return generic 404 with no patient data? yes/no

## HUM-05 — Administrator authorized access

- Patient 1002 status and schema check:
- Audit endpoint status and array/schema check:
- Sensitive values omitted from evidence? yes/no

## HUM-06 — Input validation

- Malformed JSON status and diagnostic-leak check:
- Missing-fields status and diagnostic-leak check:

## HUM-07 — Information disclosure

- Synthetic failed login status:
- Was any username/password echoed, token/cookie returned, or internal diagnostic exposed? yes/no; sanitized note:

## HUM-08 — Audit and monitoring correlation

- Correlation GUID (retain only in restricted evidence):
- API response status/header match:
- API audit event reference (route/status/UTC):
- Ángel's independent host log reference:
- Existing alert name/severity and evidence reference:
- Outcome boundary: PASS requires all API and external monitoring evidence; otherwise PARTIAL/BLOCKED/FAIL as defined in the handoff guide.

## Sanitization checklist

- [ ] No password, Bearer token, cookie, signing key or authorization header.
- [ ] No unnecessary patient name, age, consultation reason or other sensitive data.
- [ ] UTC timestamp and test ID present.
- [ ] Evidence file exists at the cited path and was reviewed.
