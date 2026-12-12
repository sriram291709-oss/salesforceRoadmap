-- Quarantine template (Databricks SQL / Spark SQL)
-- Worked example: Salesforce Opportunity, bronze -> silver
-- Data Kitchen Part 9 · nothing vanishes silently

-- 1. Quarantine table: failed rows + why they failed
CREATE TABLE IF NOT EXISTS quarantine.opportunity (
  Id               STRING,
  raw_record       STRING,          -- the whole source row as JSON, untouched
  failed_rules     ARRAY<STRING>,   -- every rule this row broke
  batch_id         STRING,
  quarantined_at   TIMESTAMP,
  resolved_at      TIMESTAMP        -- set when the row is replayed successfully
) USING DELTA;

-- 2. Validation rules: one named condition per rule (TRUE = the row breaks it)
CREATE OR REPLACE TEMP VIEW opp_checked AS
SELECT
  b.*,
  filter(array(
    CASE WHEN b.Id IS NULL                                        THEN 'missing_id'          END,
    CASE WHEN b.AccountId IS NULL                                 THEN 'missing_account'     END,
    CASE WHEN try_to_date(b.CloseDate) IS NULL                    THEN 'bad_close_date'      END,
    CASE WHEN try_to_date(b.CloseDate) > date_add(current_date(), 3650) THEN 'close_date_too_far' END,
    CASE WHEN try_cast(regexp_replace(b.Amount, '[^0-9.\\-]', '') AS DECIMAL(18,2)) IS NULL
              AND b.Amount IS NOT NULL                            THEN 'bad_amount'          END,
    CASE WHEN b.StageName IS NULL                                 THEN 'missing_stage'       END
  ), r -> r IS NOT NULL) AS failed_rules
FROM bronze.opportunity b
WHERE b.batch_id = :batch_id;

-- 3a. Passed every rule -> silver
MERGE INTO silver.opportunity s
USING (SELECT * FROM opp_checked WHERE size(failed_rules) = 0) c
ON s.Id = c.Id
WHEN MATCHED THEN UPDATE SET
  s.AccountId = c.AccountId,
  s.CloseDate = try_to_date(c.CloseDate),
  s.Amount    = try_cast(regexp_replace(c.Amount, '[^0-9.\\-]', '') AS DECIMAL(18,2)),
  s.StageName = c.StageName,
  s.batch_id  = c.batch_id
WHEN NOT MATCHED THEN INSERT (Id, AccountId, CloseDate, Amount, StageName, batch_id) VALUES (
  c.Id, c.AccountId, try_to_date(c.CloseDate),
  try_cast(regexp_replace(c.Amount, '[^0-9.\\-]', '') AS DECIMAL(18,2)), c.StageName, c.batch_id);

-- 3b. Broke any rule -> quarantine (never dropped)
INSERT INTO quarantine.opportunity
SELECT Id, to_json(struct(*)), failed_rules, batch_id, current_timestamp(), NULL
FROM opp_checked
WHERE size(failed_rules) > 0;

-- 4. Reconciliation: clean + quarantine must equal raw, or fail the job
SELECT
  r.n AS raw_rows,
  c.n AS clean_rows,
  q.n AS quarantined_rows,
  assert_true(r.n = c.n + q.n, 'Row count mismatch: rows vanished') AS check_ok
FROM      (SELECT count(*) n FROM opp_checked)                              r
CROSS JOIN (SELECT count(*) n FROM opp_checked WHERE size(failed_rules) = 0) c
CROSS JOIN (SELECT count(*) n FROM opp_checked WHERE size(failed_rules) > 0) q;

-- 5. Alert query: quarantine rate for this batch vs the last 30 batches
WITH rates AS (
  SELECT batch_id, count(*) AS quarantined
  FROM quarantine.opportunity
  WHERE quarantined_at > current_timestamp() - INTERVAL 30 DAYS
  GROUP BY batch_id
)
SELECT
  (SELECT quarantined FROM rates WHERE batch_id = :batch_id) AS this_batch,
  avg(quarantined) AS avg_batch,
  (SELECT quarantined FROM rates WHERE batch_id = :batch_id) > 2 * avg(quarantined) AS alert
FROM rates;

-- 6. Which rules break most (review weekly)
SELECT rule, count(*) AS rows_open
FROM quarantine.opportunity
LATERAL VIEW explode(failed_rules) t AS rule
WHERE resolved_at IS NULL
GROUP BY rule
ORDER BY rows_open DESC;

-- 7. Replay: after fixing the source, re-land open quarantined rows into bronze
--    with a new batch_id, run steps 2-4 again, then mark the old ones resolved.
UPDATE quarantine.opportunity
SET resolved_at = current_timestamp()
WHERE resolved_at IS NULL
  AND Id IN (SELECT Id FROM silver.opportunity WHERE batch_id = :replay_batch_id);
