WITH events AS (
    SELECT event_time, owner, operation,
           row_number() OVER (PARTITION BY event_time ORDER BY kafka_offset DESC) AS position_at_time
    FROM lab.demo.account_owner_events
    WHERE account_id = 101
),
changes AS (
    SELECT event_time, operation, owner, lag(owner) OVER (ORDER BY event_time) AS previous_owner
    FROM events
    WHERE position_at_time = 1
),
owner_change AS (
    SELECT min(event_time) AS changed_at
    FROM changes
    WHERE operation = 'u' AND previous_owner IS NOT NULL AND owner <> previous_owner
),
check_times AS (
    SELECT 1 AS position, 'before' AS moment, changed_at - INTERVAL '0.001' SECOND AS as_of
    FROM owner_change
    UNION ALL
    SELECT 2, 'at', changed_at FROM owner_change
    UNION ALL
    SELECT 3, 'after', changed_at + INTERVAL '0.001' SECOND FROM owner_change
)
SELECT checks.moment, checks.as_of, versions.owner
FROM check_times AS checks
LEFT JOIN lab.demo.account_owner_history AS versions
    ON versions.account_id = 101
    AND versions.valid_from <= checks.as_of
    AND (versions.valid_to > checks.as_of OR versions.valid_to IS NULL)
ORDER BY checks.position;
