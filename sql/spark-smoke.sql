CREATE NAMESPACE IF NOT EXISTS lab.demo;

CREATE TABLE IF NOT EXISTS lab.demo.spark_smoke (
    account_id BIGINT,
    owner STRING
) USING iceberg;

MERGE INTO lab.demo.spark_smoke AS target
USING (SELECT 101L AS account_id, 'Анна' AS owner) AS source
ON target.account_id = source.account_id
WHEN MATCHED THEN UPDATE SET owner = source.owner
WHEN NOT MATCHED THEN INSERT (account_id, owner) VALUES (source.account_id, source.owner);
