# Security findings

## Confirmed findings

None confirmed. No HUM test was sent to the authorized VM from this workstation. Source-code observations below are readiness/limitation notes, not vulnerability findings.

## Source review notes (not runtime findings)

- The current API validates JWT signature, issuer, audience, lifetime and HS256 algorithm in `src/api/Program.cs`; `IncludeErrorDetails` is disabled.
- Clinico patient access is restricted by the `paciente_id` claim before data lookup. Foreign and nonexistent records share a generic 404 body in `PacientesController`.
- Audit access is role-gated to `Administrador`; a Clinico receives forbidden behavior through the authorization policy.
- API audit events include UTC timestamp, normalized route, status, result, user and correlation ID. The store is process-local, bounded to 1,000 events, and logs structured values. It is lost when the worker process recycles; host log persistence and alerting still require direct verification.
- A valid client-supplied `X-Correlation-ID` is accepted. Treat correlation as contextual evidence and verify time/route/status with Ángel; do not claim the identifier proves event authenticity or uniqueness.
- The existing different-key test in the in-memory suite does not establish real token invalidation after IIS signing-key rotation.

No remediation to application code was made; changing the system under evaluation is outside Humberto's testing assignment.
