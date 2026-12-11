-- =====================================================================
-- Gold table template: one table per business question
-- Data Kitchen Part 8 · Databricks / Spark SQL
-- Replace everything in <angle brackets>.
-- =====================================================================

-- 1) Business question:  <write it in one sentence>
-- 2) Grain (one row =):  <e.g. stage x owner x month>
-- 3) Source (silver):    <silver tables used>

CREATE OR REPLACE TABLE gold.<question_name>
COMMENT 'Answers: <business question>. Grain: <one row = ...>. Source: <silver tables>.'
AS
SELECT
    <dimension_1>,                                 -- e.g. stage
    <dimension_2>,                                 -- e.g. owner_name
    date_trunc('MONTH', <date_column>) AS month,
    COUNT(*)                           AS <count_name>,
    SUM(<amount_column>)               AS <total_name>
FROM silver.<fact_table> f
JOIN silver.<dim_table> d
  ON f.<key> = d.<key>
WHERE <only the rows the question needs>
GROUP BY <dimension_1>, <dimension_2>, date_trunc('MONTH', <date_column>);


-- =====================================================================
-- Worked example: "Pipeline value by stage, owner and month"
-- Grain: one row = stage x owner x month
-- =====================================================================

CREATE OR REPLACE TABLE gold.pipeline_by_stage_owner_month
COMMENT 'Answers: pipeline value by stage, owner and month. Grain: stage x owner x month. Source: silver.opportunity, silver.user.'
AS
SELECT
    o.stage_name                         AS stage,
    u.full_name                          AS owner_name,
    date_trunc('MONTH', o.close_date)    AS close_month,
    COUNT(*)                             AS opportunities,
    SUM(o.amount_usd)                    AS pipeline_value_usd,
    SUM(CASE WHEN o.is_won THEN o.amount_usd ELSE 0 END) AS won_value_usd
FROM silver.opportunity o
JOIN silver.user u
  ON o.owner_id = u.user_id
WHERE o.is_deleted = false
  AND o.close_date >= add_months(current_date(), -24)
GROUP BY o.stage_name, u.full_name, date_trunc('MONTH', o.close_date);


-- Quick checks before pointing Power BI at it
SELECT COUNT(*) AS rows_in_gold FROM gold.pipeline_by_stage_owner_month;   -- expect thousands, not millions

SELECT
  (SELECT SUM(amount_usd) FROM silver.opportunity
    WHERE is_deleted = false AND close_date >= add_months(current_date(), -24)) AS silver_total,
  (SELECT SUM(pipeline_value_usd) FROM gold.pipeline_by_stage_owner_month)    AS gold_total;  -- must match
