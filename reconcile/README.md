# Reconcile: prove one number before go-live

A migration isn't done until the row count in Salesforce matches the row count in Azure. If they don't match, something got lost, and the client will find it before you do.

## 1. Count in Salesforce (SOQL)

```sql
SELECT COUNT() FROM Opportunity WHERE IsDeleted = false
```
(Or use the record count from your extract job's log for the same cutoff time.)

## 2. Count in Databricks

```sql
SELECT 'bronze' AS layer, count(*) AS n FROM bronze.opportunity WHERE batch_id = :batch_id
UNION ALL
SELECT 'silver',     count(*) FROM silver.opportunity
UNION ALL
SELECT 'quarantine', count(*) FROM quarantine.opportunity WHERE resolved_at IS NULL;
```

## 3. The check (fails the job when numbers don't match)

```sql
SELECT
  :sf_count                                   AS salesforce_rows,
  s.n                                         AS silver_rows,
  q.n                                         AS quarantined_rows,
  :sf_count - (s.n + q.n)                     AS missing_rows,
  assert_true(:sf_count = s.n + q.n, 'Reconciliation failed: rows missing') AS ok
FROM (SELECT count(*) n FROM silver.opportunity) s
CROSS JOIN (SELECT count(*) n FROM quarantine.opportunity WHERE resolved_at IS NULL) q;
```

## 4. Beyond counts (before go-live)

```sql
-- totals must match too
SELECT sum(Amount) FROM silver.opportunity;   -- compare with SUM(Amount) in a Salesforce report
-- find which Ids are missing (needs the Id list exported from Salesforce into ref.sf_ids)
SELECT r.Id FROM ref.sf_ids r LEFT ANTI JOIN silver.opportunity s ON r.Id = s.Id;
```

Data Kitchen Part 12 · Sharath Sriramoju
