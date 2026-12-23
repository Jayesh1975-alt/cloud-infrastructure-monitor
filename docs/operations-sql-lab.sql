-- Optional SQL practice for infrastructure operations reporting.
-- This is a small SQLite exercise with illustrative sample incidents,
-- not live telemetry collected from AWS.

CREATE TABLE IF NOT EXISTS incidents (
    incident_id       INTEGER PRIMARY KEY,
    service_name      TEXT NOT NULL,
    severity          TEXT NOT NULL,
    detected_at_utc   TEXT NOT NULL,
    recovered_at_utc  TEXT,
    recovery_method   TEXT NOT NULL,
    status            TEXT NOT NULL CHECK (status IN ('open', 'recovered'))
);

DELETE FROM incidents;

INSERT INTO incidents
    (service_name, severity, detected_at_utc, recovered_at_utc, recovery_method, status)
VALUES
    ('nginx', 'warning', '2026-12-20T10:00:00Z', '2026-12-20T10:00:08Z', 'systemd restart', 'recovered'),
    ('ec2-cpu', 'critical', '2026-12-20T11:10:00Z', NULL, 'manual investigation', 'open'),
    ('nginx', 'warning', '2026-12-21T08:15:00Z', '2026-12-21T08:15:12Z', 'systemd restart', 'recovered');

-- Incident count by service and severity.
SELECT service_name, severity, COUNT(*) AS incident_count
FROM incidents
GROUP BY service_name, severity
ORDER BY incident_count DESC;

-- Mean time to recovery (seconds) for recovered incidents.
SELECT
    service_name,
    ROUND(AVG(
        (julianday(recovered_at_utc) - julianday(detected_at_utc)) * 86400
    ), 2) AS mean_time_to_recovery_seconds
FROM incidents
WHERE status = 'recovered' AND recovered_at_utc IS NOT NULL
GROUP BY service_name;

-- List unresolved incidents requiring operator attention.
SELECT incident_id, service_name, severity, detected_at_utc, recovery_method
FROM incidents
WHERE status = 'open'
ORDER BY detected_at_utc;
