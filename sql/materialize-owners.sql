MERGE INTO lab.demo.account_owner_history AS history
USING (
    WITH affected AS (
        SELECT DISTINCT account_id FROM accounts_batch
    ),
    events_in_time_order AS (
        SELECT events.*,
               row_number() OVER (
                   PARTITION BY account_id, event_time
                   ORDER BY kafka_offset DESC
               ) AS instant_rank
        FROM lab.demo.account_owner_events AS events
        JOIN affected USING (account_id)
    ),
    states AS (
        SELECT account_id, owner, event_time,
               lag(owner) OVER (PARTITION BY account_id ORDER BY event_time) AS previous_owner
        FROM events_in_time_order
        WHERE instant_rank = 1
    ),
    periods AS (
        SELECT account_id, owner, event_time AS valid_from,
               lead(event_time) OVER (PARTITION BY account_id ORDER BY event_time) AS valid_to
        FROM states
        WHERE NOT (owner <=> previous_owner)
    ),
    desired AS (
        SELECT * FROM periods WHERE owner IS NOT NULL
    ),
    existing AS (
        SELECT history.*
        FROM lab.demo.account_owner_history AS history
        JOIN affected USING (account_id)
    )
    SELECT coalesce(desired.account_id, existing.account_id) AS account_id,
           coalesce(desired.valid_from, existing.valid_from) AS valid_from,
           desired.owner,
           desired.valid_to,
           desired.account_id IS NULL AS remove_version
    FROM desired
    FULL OUTER JOIN existing
        ON existing.account_id = desired.account_id AND existing.valid_from = desired.valid_from
) AS version
ON history.account_id = version.account_id AND history.valid_from = version.valid_from
WHEN MATCHED AND version.remove_version THEN DELETE
WHEN MATCHED AND NOT (history.owner <=> version.owner AND history.valid_to <=> version.valid_to)
    THEN UPDATE SET owner = version.owner, valid_to = version.valid_to
WHEN NOT MATCHED AND NOT version.remove_version THEN
    INSERT (account_id, owner, valid_from, valid_to)
    VALUES (version.account_id, version.owner, version.valid_from, version.valid_to)
